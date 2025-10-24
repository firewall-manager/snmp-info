#!/usr/bin/perl -w

# $Id$

# ============================================================================
# 设备兼容性矩阵生成工具
# ============================================================================
# 用途：从DeviceMatrix.txt数据文件生成HTML格式的设备兼容性矩阵
# 功能：解析设备数据，生成HTML报告和可选的GraphViz图形
# 输出：DeviceMatrix.html（HTML报告）、DeviceMatrix.png（图形，可选）
# ============================================================================

# 配置文件和输出文件路径
$DevMatrix = '../DeviceMatrix.txt';  # 输入数据文件
$DevHTML   = 'DeviceMatrix.html';     # HTML输出文件
$DevPNG    = 'DeviceMatrix.png';      # PNG图形输出文件
$Attributes= {};                      # 属性统计哈希

# 解析数据文件，构建设备矩阵数据结构
$matrix = parse_data($DevMatrix);

# 尝试生成GraphViz图形（可选功能）
eval "use GraphViz::Data::Structure;";
if ($@) {
    print "GraphViz::Data::Structure not installed. $@\n";
} else {
    # 构建图形数据结构
    my %graph = ();
    foreach my $vendor (sort sort_nocase keys %$matrix){
        $graph{$vendor} = {};
        foreach my $family  (sort sort_nocase keys %{$matrix->{$vendor}->{families}} ){
            my @models;
            # 处理模型名称，支持逗号分隔的多个模型
            foreach my $mod (keys %{$matrix->{$vendor}->{families}->{$family}->{models}}){
                push(@models,split(/\s*,\s*/,$mod));
            }
            if (scalar @models){
                $graph{$vendor}->{$family}=\@models;
            } else {
                $graph{$vendor}->{$family}=[];
            }

        }
    }
    
    # 生成GraphViz图形
    my $now = scalar localtime;
    my $gvds = GraphViz::Data::Structure->new(\%graph,Orientation=>'vertical',
        Colors=> 'Deep',
        graph => {label=>"SNMP::Info and Netdisco Supported Devices \n $now",'fontpath'=>'/usr/local/netdisco','fontname'=>'lucon',concentrate=>'true','overlap'=>'false',spline=>'true',bgcolor=>'wheat'},
        node  => {fontname=>'lucon'},
        );
    $gvds->graph()->as_png($DevPNG);
}

# 开始生成HTML文件
print "Creating $DevHTML\n";
open (HTML, "> $DevHTML") or die "Can't open $DevHTML. $!\n";
$old_fh = select(HTML);  # 保存当前文件句柄，切换到HTML输出

# 输出HTML头部
&html_head;

# 生成厂商索引
print_vendors($matrix);

# 遍历所有厂商，生成详细的设备兼容性信息
foreach my $vendor (sort sort_nocase keys %$matrix){
    # 输出厂商标题和锚点
    print "<A NAME=\"$vendor\"><SPAN CLASS=\"vendor\"><B>$vendor</B></SPAN></A>\n";
    print "<DL>\n";

    # 输出厂商级别的注释
    my $vendor_defaults = $matrix->{$vendor}->{defaults};
    print_notes($vendor_defaults,1);

    # 遍历厂商下的所有产品系列
    my $families = $matrix->{$vendor}->{families};
    foreach my $family (sort sort_nocase keys %$families ) {
        print "<DT>$family Family\n";

        # 输出产品系列级别的注释
        my $family_defaults = $families->{$family}->{defaults};
        print_notes($family_defaults,2);

        # 遍历产品系列下的所有型号
        my $models = $families->{$family}->{models};
        foreach my $model (sort sort_nocase keys %$models ){
            my $model_defaults = $models->{$model}->{defaults};
            print "<DD>$model\n";
            print "<DL>\n";
            
            # 输出型号级别的注释
            print_notes($model_defaults,3);

            # 生成属性表格
            print "<DT><DD><TABLE BORDER=1>\n";
            print_headers();
            print "<TR>\n";
            
            # 遍历所有属性，按优先级显示值（型号 > 系列 > 厂商）
            foreach my $a (sort sort_nocase keys %$Attributes) {
                my $val;
                next if $a eq 'note';  # 跳过注释属性
                $val = ['-'];          # 默认值
                $class = 'none';       # 默认CSS类
                
                # 按优先级查找属性值
                if (defined $model_defaults->{$a}) {
                    $val = $model_defaults->{$a};
                    $class = 'model';   # 型号级别
                } elsif (defined $family_defaults->{$a}){
                    $val = $family_defaults->{$a};
                    $class = 'family'; # 系列级别
                } elsif (defined $vendor_defaults->{$a}){
                    $val = $vendor_defaults->{$a};
                    $class = 'vendor'; # 厂商级别
                }
                
                # 输出属性值，多个值用<BR>分隔
                print "  <TD CLASS='$class'>",join("<BR>\n",@$val),"</TD>\n";
            }
            print "</TR></TABLE>\n";
            print "</DL>\n";
        }
    }
    print "</DL>\n";
}


# 输出HTML尾部
&html_tail;

# 恢复原始文件句柄并关闭HTML文件
select ($old_fh);
close (HTML) or die "Can't write $DevHTML. $!\n";

# ============================================================================
# 数据结构说明
# ============================================================================
# Matrix（主矩阵）结构：
#   ( vendor => { families  => { family => family_hash },
#                  defaults => { cmd    => [values]    },
#               }
#   )

# Family Hash（产品系列哈希）结构：
#   ( models   => { model => model_hash },
#     defaults => { cmd   => [values]   }
#   )

# Model Hash（型号哈希）结构：
#   ( defaults => { cmd => [values] } )
# ============================================================================
# ============================================================================
# 数据解析函数
# ============================================================================
# 功能：解析DeviceMatrix.txt文件，构建设备兼容性矩阵数据结构
# 输入：数据文件路径，可选的忽略命令列表
# 输出：完整的设备矩阵哈希结构
# ============================================================================
sub parse_data {
    my $file = shift;                    # 数据文件路径
    my %ignore = map { $_ => 1  }  @_;   # 要忽略的命令哈希
    my $Matrix;                          # 主矩阵数据结构

    # 读取数据文件
    my @Lines;
    open (DM, "< $file") or die "Can't open $file. $!\n";
    {
        @Lines = <DM>;
    }
    close (DM);

    # 初始化解析状态变量
    my ($device,$family,$vendor,$class);
    
    # 逐行解析数据文件
    foreach my $line (@Lines){
        chomp($line);
        
        # 移除注释（#开头的部分）
        $line =~ s/#.*//;

        # 跳过空行
        next if $line =~ /^\s*$/;

        # 去除首尾空白字符
        $line =~ s/^\s+//;
        $line =~ s/\s+$//;

        # 解析命令和值（格式：command: value）
        my ($cmd,$value);
        if ($line =~ /^([a-z-_]+)\s*:\s*(.*)$/) {
            $cmd = $1;  $value = $2;
        } else {
            print "What do i do with this line : $line \n";
            next;
        }

        # 检查是否要忽略此命令
        if (exists $ignore{$cmd}){
            print "Ignoring $cmd\n";
        }
        
        # 处理层次结构命令（vendor, family, device）
        if ($cmd eq 'device-vendor'){
            # 设置厂商，重置系列和型号
            $vendor = $value;
            $family = $model = undef;
            $Matrix->{$vendor} = {} unless defined $Matrix->{$vendor};
            $class = $Matrix->{$vendor};
            $class->{defaults}->{type}='vendor';
            next;
        }

        if ($cmd eq 'device-family'){
            # 设置产品系列，重置型号
            $family = $value;
            $model = undef;
            print "$family has no vendor.\n" unless defined $vendor;
            $Matrix->{$vendor}->{families}->{$family} = {}
                unless defined $Matrix->{$vendor}->{families}->{$family};
            $class = $Matrix->{$vendor}->{families}->{$family};
            $class->{defaults}->{type}='family';
            next;
        }

        if ($cmd eq 'device') {
            # 设置具体型号
            $model = $value;
            print "$model has no family.\n" unless defined $family;
            print "$model has no vendor.\n" unless defined $vendor;
            $Matrix->{$vendor}->{families}->{$family}->{models}->{$model} = {}
                unless defined $Matrix->{$vendor}->{families}->{$family}->{models}->{$model};
            $class = $Matrix->{$vendor}->{families}->{$family}->{models}->{$model};
            $class->{defaults}->{type}='device';
            next;
        }

        # 存储属性到当前类别的默认值中
        push (@{$class->{defaults}->{$cmd}} , $value);
        $Attributes->{$cmd}++;  # 统计属性出现次数
    }

    return $Matrix;
}

# ============================================================================
# 辅助函数：不区分大小写的排序比较器
# ============================================================================
sub sort_nocase {
    return lc($a) cmp lc($b);
}

sub print_notes {
    my $defaults = shift;
    my $level    = shift;
    my $notes    = $defaults->{note} || [];
    foreach my $note (@$notes){
        if ($note =~ s/^!//){
            $note = '<SPAN CLASS="note">' . $note . '</SPAN>';
        }
    }
    if (scalar @$notes){
        print "<DT>\n";
        my $print_note = join("\n<LI>",@$notes);
        print "<UL TYPE='square'><LI>$print_note</UL>\n";
    }
}

sub print_vendors {
    my $matrix=shift;
    print "<h1>Device Vendors</h1>\n";
    foreach my $vendor (sort sort_nocase keys %$matrix){
        print "[<A HREF=\"#$vendor\">$vendor</A>]\n";
    }
    print "<HR>\n";
}

sub html_head {
    print <<"end_head";
<HTML>
<HEAD>
<TITLE>SNMP::Info - Device Compatibility Matrix</TITLE>
<STYLE TYPE="text/css" MEDIA="screen">
<!--
    BODY    { font-family:arial,helvetica,sans-serif; font-size:12pt; }
    TD      { font-family:arial,helvetica,sans-serif; font-size:10pt; }
    TH      { font-family:arial,helvetica,sans-serif; font-size:10pt; background:#F0F0F0; }
    H1      { font-family:arial,helvetica,sans-serif; font-size:14pt; }
    .vendor { font-size:12pt; color:#777777; }
    .family { font-size:12pt; color:blue; }
    .model  { font-size:12pt; color:red; }
    .note   { color:red; }
//-->
</STYLE>
</HEAD>
<BODY>
<h1>SNMP::Info - Device Compatibility Matrix</h1>
<P>
end_head
}

sub html_tail {
    print <<'end_tail';
<HR>
<h1>Color Key</h1>
[<SPAN CLASS="model">Model Attribute</SPAN>]
[<SPAN CLASS="family">Family Attribute</SPAN>]
[<SPAN CLASS="vendor">Vendor Attribute</SPAN>]
<h1>Attribute Key</h1>
A value of <B>-</B> signifies the information is not specified and can not
be assumed working.
<TABLE BORDER=1>
<TR>
    <TD>Arpnip</TD>
    <TD>Ability to collect ARP tables for MAC to IP translation.</TD>
</TR>
<TR>
    <TD>Class</TD>
    <TD>SNMP::Info Class the the device currently uses.  Devices using more generic
        interfaces like <tt>Layer2</tt> or <tt>Layer3</tt> may eventually get their
        own subclass.
    </TD>
</TR>
<TR>
    <TD>Duplex</TD>
    <TD>Ability to cull duplex settings from device.<BR>
        <UL>
            <LI><tt>no</tt> - Can't recover current or admin setting.
            <LI><tt>link</tt> - Can get current setting only.
            <LI><tt>both</tt> - Can get admin and link setting.
            <LI><tt>write</tt> - Can get admin and link setting and perform sets.
        </UL>
    </TD>
</TR>
<TR>
    <TD>Macsuck</TD>
    <TD>Ability to get CAM tables for MAC to switch port mapping.<BR>
        <UL>
            <LI><TT>no</TT> - Have not found an SNMP method to get data yet.
            <LI><TT>yes</TT> - Can get through normal SWITCH-MIB method.
            <LI><TT>vlan</TT> - Have to re-connect to each VLAN and then fetch with normal
        method.
        </UL>
    </TD>
</TR>
<TR>
    <TD>Modules</TD>
    <TD>Ability to gather hardware module information.</TD>
</TR>
<TR>
    <TD>Portmac</TD>
    <TD>Whether the device will list the MAC address of the switch port on each
        switch port when doing a Macsuck.
    </TD>
</TR>
<TR>
    <TD>Topo</TD>
    <TD>Ability to get Layer 2 Topology Information from device if the
        protocol is enabled.  SNMP::Info supports querying Link Layer
        Discovery Protocol (LLDP), Cisco Discovery Protocol (CDP),
        SynOptics/Bay/Nortel/Avaya Network Management Protocol (SONMP),
        Foundry/Brocade Discovery Protocol (FDP), Extreme Discovery
        Protocol (EDP), and Alcatel Mapping Adjacency Protocol (AMAP).
    </TD>
</TR>
<TR>
    <TD>Ver</TD>
    <TD>SNMP Protocol Version the device has to use.</TD>
</TR>
<TR>
    <TD>Vlan</TD>
    <TD>Ability to get VLAN port assignments.<BR>
        <UL>
            <LI><TT>no</TT> - Have not found an SNMP method to get data yet.
            <LI><TT>yes</TT> - Can read information.
            <LI><TT>write</TT> - Can read and write (set).
        </UL>
    </TD>
</TR>
</TABLE>
</BODY>
</HTML>
end_tail

}

sub print_headers {
    print "<TR>\n";
    foreach my $a (sort sort_nocase keys %$Attributes) {
        next if $a eq 'note';
        print "  <TH>$a</TH>\n";
    }
    print "</TR>\n";
}
