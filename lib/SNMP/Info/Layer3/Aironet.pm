# SNMP::Info::Layer3::Aironet - Cisco Aironet无线设备SNMP接口模块
#
# 本模块提供对运行Aironet软件（非IOS）的Cisco Aironet无线设备的SNMP信息获取功能
# 支持无线接入点、网桥等Aironet设备的网络管理
#
# Copyright (c) 2008 Max Baker changes from version 0.8 and beyond.
#
# Copyright (c) 2002,2003 Regents of the University of California
# All rights reserved.
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
#
#     * Redistributions of source code must retain the above copyright notice,
#       this list of conditions and the following disclaimer.
#     * Redistributions in binary form must reproduce the above copyright
#       notice, this list of conditions and the following disclaimer in the
#       documentation and/or other materials provided with the distribution.
#     * Neither the name of the University of California, Santa Cruz nor the
#       names of its contributors may be used to endorse or promote products
#       derived from this software without specific prior written permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
# ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE
# LIABLE FOR # ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
# CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
# SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
# INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
# CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
# ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
# POSSIBILITY OF SUCH DAMAGE.

package SNMP::Info::Layer3::Aironet;

use strict;
use warnings;
use Exporter;

# 导入基础三层功能模块
use SNMP::Info::Layer3;

# 定义继承关系，继承基础三层功能和导出器
@SNMP::Info::Layer3::Aironet::ISA       = qw/SNMP::Info::Layer3 Exporter/;
@SNMP::Info::Layer3::Aironet::EXPORT_OK = qw//;

our ( $VERSION, %MIBS, %FUNCS, %GLOBALS, %MUNGE );

$VERSION = '3.974000';

# 定义所需的MIB信息，合并基础三层MIB和Aironet专用MIB
%MIBS = (
    %SNMP::Info::Layer3::MIBS,                 # 基础三层MIB
    'AWCVX-MIB'        => 'awcIfTable',        # Aironet无线控制器接口表
    'IEEE802dot11-MIB' => 'dot11StationID',    # IEEE 802.11无线站点ID
);

# 定义全局变量映射，合并基础三层全局变量和Aironet专用变量
%GLOBALS = (
    %SNMP::Info::Layer3::GLOBALS,              # 基础三层全局变量
    'mac' => 'dot11StationID.2',               # 无线端MAC地址

    # AWC以太网表相关
    'awc_duplex' => 'awcEtherDuplex.0',        # AWC以太网双工设置
);

# 定义函数映射，合并基础三层函数和Aironet专用函数
%FUNCS = (
    %SNMP::Info::Layer3::FUNCS,                # 基础三层函数
    'i_mac2' => 'ifPhysAddress',               # 接口物理地址（备用）
    'i_mtu2' => 'ifMtu',                       # 接口MTU（备用）
    'i_ssid' => 'dot11DesiredSSID',            # 无线SSID

    # 网桥MIB重写
    'fw_mac2'   => 'dot1dTpFdbAddress',        # 转发数据库MAC地址（备用）
    'fw_port2'  => 'dot1dTpFdbPort',           # 转发数据库端口（备用）
    'bp_index2' => 'dot1dBasePortIfIndex',     # 网桥端口接口索引（备用）

    # AWC接口表（awcIfTable）
    'awc_default_mac' => 'awcIfDefaultPhysAddress',    # AWC接口默认MAC地址
    'awc_mac'         => 'awcIfPhysAddress',           # AWC接口物理MAC地址
    'awc_ip'          => 'awcIfIpAddress',             # AWC接口IP地址
    'awc_netmask'     => 'awcIfIpNetMask',             # AWC接口子网掩码
    'awc_msdu'        => 'awcIfMSDUMaxLength',         # AWC接口MSDU最大长度
);

# 定义数据转换函数映射，合并基础三层转换函数和Aironet专用转换函数
%MUNGE = (

    # 继承所有内置的数据转换函数
    %SNMP::Info::Layer3::MUNGE,                        # 基础三层数据转换
    'i_mac2'  => \&SNMP::Info::munge_mac,              # MAC地址转换
    'awc_mac' => \&SNMP::Info::munge_mac,              # AWC MAC地址转换
    'fw_mac2' => \&SNMP::Info::munge_mac,              # 转发数据库MAC地址转换
);

# 获取操作系统类型
# 返回Aironet设备的操作系统标识
sub os {
    return 'aironet';
}

# 获取操作系统版本
# 从设备描述信息中提取Aironet软件版本号
sub os_ver {
    my $aironet = shift;
    my $descr   = $aironet->description() || '';

    # 匹配格式1: "CAP340 11.21", "AP4800-E 11.21" 等
    # 提取AP型号后的版本号（如11.21）
    if ( $descr =~ /AP\d{3,4}(-\D+)?\s+(\d{2}\.\d{2})/ ) {
        return $2;
    }

    # 匹配格式2: "Series AP 11.21" 等
    # 提取Series AP后的版本号
    if ( $descr =~ /Series\s*AP\s+(\d{2}\.\d{2})/ ) {
        return $1;
    }

    # 如果无法匹配任何格式，返回undef
    return;
}

# 重写网桥端口索引，将无线端口映射到透明网桥端口
# 将Aironet无线接口硬编码映射到网桥端口0
sub bp_index {
    my $aironet    = shift;
    my $interfaces = $aironet->interfaces();
    my $bp_index   = $aironet->bp_index2();

    # 遍历所有接口，查找AWC（Aironet Wireless Controller）接口
    foreach my $iid ( keys %$interfaces ) {
        my $port = $interfaces->{$iid};

        # 如果接口名称包含"awc"，将其映射到网桥端口0
        # 这样可以将无线端口硬编码到透明网桥端口
        if ( $port =~ /awc/ ) {
            $bp_index->{0} = $iid;
        }
    }

    # 返回更新后的网桥端口索引映射
    # 键：网桥端口号，值：接口索引
    return $bp_index;
}

# 将静态表添加到转发表中
# 合并转发数据库和静态MAC地址表，使无线MAC地址能够被正确报告
sub fw_mac {
    my $aironet = shift;
    my $fw_mac  = $aironet->fw_mac2();     # 转发数据库MAC地址
    my $fw_port = $aironet->fw_port2();    # 转发数据库端口
    my $bs_mac  = $aironet->bs_mac();      # 静态MAC地址表

    # 移除端口0的转发表条目，只保留端口0的静态条目
    # 这样可以避免转发表条目与静态条目冲突
    foreach my $fw ( keys %$fw_mac ) {
        my $port = $fw_port->{$fw};
        next unless defined $port;
        delete $fw_mac->{$fw} if $port == 0;
    }

    # 将静态MAC地址表添加到转发表中
    # 处理静态表条目的索引格式（移除.0后缀）
    foreach my $bs ( keys %$bs_mac ) {
        my $entry = $bs;
        $entry =~ s/\.0$//;                    # 移除.0后缀
        $fw_mac->{$entry} = $bs_mac->{$bs};    # 添加静态MAC地址到转发表
    }

    # 返回合并后的转发MAC地址表
    # 键：MAC地址索引，值：MAC地址
    return $fw_mac;
}

# 将静态表端口映射添加到转发表中
# 合并转发数据库端口映射和静态端口映射
sub fw_port {
    my $aironet = shift;
    my $fw_port = $aironet->fw_port2();    # 转发数据库端口映射
    my $bs_port = $aironet->bs_port();     # 静态端口映射

    # 将静态端口映射添加到转发表端口映射中
    # 处理静态表条目的索引格式（移除.0后缀）
    foreach my $bs ( keys %$bs_port ) {
        my $entry = $bs;
        $entry =~ s/\.0$//;                      # 移除.0后缀
        $fw_port->{$entry} = $bs_port->{$bs};    # 添加静态端口映射到转发表
    }

    # 返回合并后的转发端口映射表
    # 键：端口索引，值：端口号
    return $fw_port;
}

# 获取接口双工设置
# 为每个以太网端口添加AWC双工设置值
sub i_duplex {
    my $aironet    = shift;
    my $interfaces = $aironet->interfaces();    # 接口信息
    my $awc_duplex = $aironet->awc_duplex();    # AWC以太网双工设置

    my %i_duplex;

    # 遍历所有接口，查找FEC（Fast Ethernet Controller）接口
    foreach my $iid ( keys %$interfaces ) {
        my $name = $interfaces->{$iid};

        # 如果接口名称包含"fec"，应用AWC双工设置
        # FEC接口是Aironet设备上的快速以太网控制器接口
        if ( $name =~ /fec/ ) {
            $i_duplex{$iid} = $awc_duplex;
        }
    }

    # 返回接口双工设置哈希表
    # 键：接口索引，值：双工设置
    return \%i_duplex;
}

# 获取接口MAC地址
# 用AWC MAC地址覆盖接口MAC地址，如果AWC MAC地址已设置
sub i_mac {
    my $aironet = shift;

    my $i_mac   = $aironet->i_mac2();     # 接口MAC地址（备用）
    my $awc_mac = $aironet->awc_mac();    # AWC接口MAC地址

    # 遍历所有AWC MAC地址条目
    foreach my $iid ( keys %$awc_mac ) {

        # 跳过未定义的接口MAC地址
        next unless defined $i_mac->{$iid};

        # 用AWC MAC地址覆盖接口MAC地址
        $i_mac->{$iid} = $awc_mac->{$iid};
    }

    # 返回更新后的接口MAC地址哈希表
    # 键：接口索引，值：MAC地址
    return $i_mac;
}

# 获取需要忽略的接口列表
# 忽略类型为"rptr"（中继器）和"lo"（回环）的接口
sub i_ignore {
    my $aironet    = shift;
    my $interfaces = $aironet->interfaces();

    my %i_ignore;

    # 遍历所有接口，查找需要忽略的接口类型
    foreach my $if ( keys %$interfaces ) {

        # 如果接口名称包含"rptr"（中继器）或"lo"（回环），则忽略该接口
        $i_ignore{$if}++ if ( $interfaces->{$if} =~ /(rptr|lo)/ );
    }

    # 返回需要忽略的接口哈希表
    # 键：接口索引，值：忽略标志
    return \%i_ignore;
}

# 获取设备厂商
# 返回Cisco作为Aironet设备的厂商标识
sub vendor {
    return 'cisco';
}

1;
__END__


=head1 NAME

SNMP::Info::Layer3::Aironet - Perl5 Interface to Cisco Aironet Wireless
Devices running Aironet software, not IOS

=head1 AUTHOR

Max Baker

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $aironet = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myswitch',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class      = $aironet->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

SNMP::Info subclass to provide access to SNMP data for an Aironet device
running Aironet software, not cisco IOS.

Note there are two classes for Aironet devices :

=over

=item SNMP::Info::Layer3::Aironet

This class is for devices running Aironet software (older)

=item SNMP::Info::Layer2::Aironet

This class is for devices running Cisco IOS software (newer)

=back

For speed or debugging purposes you can call the subclass directly, but not
after determining a more specific class using the method above.

 my $aironet = new SNMP::Info::Layer3::Aironet(...);

=head2 Inherited Classes

=over

=item SNMP::Info::Layer3

=back

=head2 Required MIBs

=over

=item F<AWCVX-MIB>

=item F<IEEE802dot11-MIB>

=back

=head1 GLOBALS

These are methods that return scalar value from SNMP

=over

=item $aironet->awc_duplex()

Gives the admin duplex setting for the Ethernet Port.

C<awcEtherDuplex.0>

=item $aironet->mac()

Gives the MAC Address of the wireless side

C<dot11StationID.2>

=item $aironet->os()

'aironet'

=item $aironet->os_ver

Tries to cull the version from the description field.

=item $aironet->vendor()

Returns 'cisco'.

=back

=head2 Globals imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"GLOBALS"> for details.

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=head2 Overrides

=over

=item $aironet->bp_index()

Takes the bp_index() value from SNMP::Info::Bridge and overrides the wireless
port to be assigned to the transparent bridge port (port 0)

=item $aironet->fw_mac()

Adds static table entries from bs_mac() to port 0 so that wireless MAC
addresses will be reported.  Forwarding table entries for port 0 are removed.

=item $aironet->fw_port()

Adds the static table port mappings to the forwarding table port mappings by
adding bs_port() to fw_port()

=item $aironet->i_duplex()

Adds the value of awc_duplex() to each Ethernet port seen.

=item $aironet->i_mac()

Overrides the values for i_mac with the value from awc_mac() if they are set.

=item $aironet->i_ignore()

Ignores ports that are of type ``rptr'' and ``lo''.

=back

=head2 Aironet specific items

=over

=item $aironet->awc_default_mac()

Gives the default MAC address of each interface.

C<awcIfDefaultPhysAddress>

=item $aironet->awc_mac()

Gives the actual MAC address of each interface.

C<awcIfPhysAddress>

=item $aironet->awc_ip()

Gives the IP Address assigned to each interface.

C<awcIfIpAddress>

=item $aironet->awc_netmask()

Gives the NetMask for each interface.

C<awcIfIpNetMask>

=item $aironet->awc_msdu()

C<awcIfMSDUMaxLength>

=back

=head2 Table Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"TABLE METHODS"> for details.

=cut
