# SNMP::Info::Layer3::Huawei - 华为网络设备SNMP接口模块
#
# 本模块提供对华为网络设备的SNMP信息获取功能
# 支持华为交换机和路由器的网络管理
#
# Copyright (c) 2018 Jeroen van Ingen and Eric Miller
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

package SNMP::Info::Layer3::Huawei;

use strict;
use warnings;
use Exporter;

# 导入基础三层功能模块
use SNMP::Info::Layer3;

# 导入IEEE 802.3ad链路聚合功能模块
use SNMP::Info::IEEE802dot3ad;

# 定义继承关系，继承IEEE 802.3ad、基础三层功能和导出器
@SNMP::Info::Layer3::Huawei::ISA = qw/
    SNMP::Info::IEEE802dot3ad
    SNMP::Info::Layer3
    Exporter
    /;

# 定义导出函数
@SNMP::Info::Layer3::Huawei::EXPORT_OK = qw//;

our ( $VERSION, %GLOBALS, %MIBS, %FUNCS, %MUNGE );

$VERSION = '3.974000';

# 定义所需的MIB信息，合并基础三层、IEEE 802.3ad和华为专用MIB
%MIBS = (
    %SNMP::Info::Layer3::MIBS,           # 基础三层MIB
    %SNMP::Info::IEEE802dot3ad::MIBS,    # IEEE 802.3ad链路聚合MIB
    'HUAWEI-MIB'               => 'quidway',              # 华为基础MIB
    'HUAWEI-PORT-MIB'          => 'hwEthernetDuplex',     # 华为端口MIB
    'HUAWEI-IF-EXT-MIB'        => 'hwTrunkIfIndex',       # 华为接口扩展MIB
    'HUAWEI-L2IF-MIB'          => 'hwL2IfPortIfIndex',    # 华为二层接口MIB
    'HUAWEI-POE-MIB'           => 'hwPoePower',           # 华为PoE MIB
    'HUAWEI-SYS-MAN-MIB'       => 'hwPatchVersion',       # 华为系统管理MIB
    'HUAWEI-ENTITY-EXTENT-MIB' => 'hwEntityFanState',     # 华为实体扩展MIB
);

# 定义全局变量映射，合并基础三层全局变量
%GLOBALS = (
    %SNMP::Info::Layer3::GLOBALS,                         # 基础三层全局变量
);

# 定义函数映射，合并基础三层、IEEE 802.3ad和华为专用函数
%FUNCS = (
    %SNMP::Info::Layer3::FUNCS,                           # 基础三层函数
    %SNMP::Info::IEEE802dot3ad::FUNCS,                    # IEEE 802.3ad函数

    # HUAWEI-PORT-MIB::hwEthernetTable - 华为以太网表
    'hw_eth_speed_admin' => 'hwEthernetSpeedSet',               # 以太网速度设置
    'hw_eth_duplex'      => 'hwEthernetDuplex',                 # 以太网双工
    'hw_eth_auto'        => 'hwEthernetNegotiation',            # 以太网自动协商
    'hw_eth_frame_len'   => 'hwEthernetJumboframeMaxLength',    # 以太网巨帧最大长度

    # HUAWEI-PORT-MIB::hwPhysicalPortTable - 华为物理端口表
    'hw_phy_port_slot' => 'hwPhysicalPortInSlot',               # 物理端口插槽

    # HUAWEI-IF-EXT-MIB::hwTrunkIfTable - 华为中继接口表
    'hw_trunk_if_idx' => 'hwTrunkIfIndex',                      # 中继接口索引
    'hw_trunk_entry'  => 'hwTrunkValidEntry',                   # 中继有效条目

    # HUAWEI-L2IF-MIB::hwL2IfTable - 华为二层接口表
    'hw_l2if_port_idx' => 'hwL2IfPortIfIndex',                  # 二层接口端口索引

    # HUAWEI-POE-MIB::hwPoePortTable - 华为PoE端口表
    'hw_peth_port_admin'  => 'hwPoePortEnable',                 # PoE端口管理状态
    'hw_peth_port_status' => 'hwPoePortPowerStatus',            # PoE端口电源状态
    'hw_peth_port_class'  => 'hwPoePortPdClass',                # PoE端口设备类别
    'hw_peth_port_power'  => 'hwPoePortConsumingPower',         # PoE端口消耗功率

    # HUAWEI-POE-MIB::hwPoeSlotTable - 华为PoE插槽表
    'peth_power_watts'       => 'hwPoeSlotMaximumPower',        # PoE插槽最大功率
    'peth_power_consumption' => 'hwPoeSlotConsumingPower',      # PoE插槽消耗功率
    'peth_power_threshold'   =>
        'hwPoeSlotPowerUtilizationThreshold',                   # PoE插槽功率利用率阈值

    # HUAWEI-ENTITY-EXTENT-MIB::hwFanStatusTable - 华为风扇状态表
    'hw_fan_state' => 'hwEntityFanState',                       # 风扇状态
    'hw_fan_descr' => 'hwEntityFanDesc',                        # 风扇描述

    # HUAWEI-ENTITY-EXTENT-MIB::hwPwrStatusTable - 华为电源状态表
    'hw_pwr_state' => 'hwEntityPwrState',                       # 电源状态
    'hw_pwr_descr' => 'hwEntityPwrDesc',                        # 电源描述

    # HUAWEI-SYS-MAN-MIB::hwPatchFileTable - 华为补丁文件表
    'hw_patch_version' => 'hwPatchVersion',                     # 补丁版本
);

# 定义数据转换函数映射，合并基础三层、IEEE 802.3ad和华为专用转换函数
%MUNGE = (
    %SNMP::Info::Layer3::MUNGE,           # 基础三层数据转换
    %SNMP::Info::IEEE802dot3ad::MUNGE,    # IEEE 802.3ad数据转换
    'hw_peth_port_admin' =>
        \&SNMP::Info::Layer3::Huawei::munge_hw_peth_admin,    # PoE端口管理状态转换
    'peth_power_watts' =>
        \&SNMP::Info::Layer3::Huawei::munge_hw_peth_power,    # PoE功率转换
    'peth_power_consumption' =>
        \&SNMP::Info::Layer3::Huawei::munge_hw_peth_power,    # PoE功率消耗转换
    'hw_peth_port_status' =>
        \&SNMP::Info::Layer3::Huawei::munge_hw_peth_status,    # PoE端口状态转换
    'hw_peth_port_class' =>
        \&SNMP::Info::Layer3::Huawei::munge_hw_peth_class,     # PoE端口类别转换
);

# 获取华为设备的厂商信息
# 返回固定的华为厂商标识
sub vendor {
    return "huawei";
}

# 获取华为设备的操作系统信息
# 从系统描述中识别华为的操作系统类型
sub os {
    my $huawei = shift;

    # 获取系统描述信息
    my $descr = $huawei->description();

    # 检查是否为VRP操作系统
    # VRP (Versatile Routing Platform) 是华为的主要网络操作系统
    if ( defined($descr) && $descr =~ /\b(VRP)\b/ ) {
        return $1;
    }

    # 检查是否为云山操作系统
    # YunShan OS 是华为的云操作系统
    elsif ( defined($descr) && $descr =~ /\b(YunShan OS)\b/i ) {
        return "YunShan OS";
    }

    # 如果无法识别，返回默认的华为标识
    else {
        return "huawei";
    }
}

# 获取华为设备的操作系统版本
# 从系统描述中提取版本信息，优先使用统一的V600R023C10SPC500格式
sub os_ver {
    my $huawei = shift;

    # 获取补丁版本信息
    my $patchstr = $huawei->_os_patch();

    # 优先从sysDescr中提取统一的V600R023C10SPC500格式版本字符串
    # 我们修剪基础内核版本如5.170，使netdisco库存页面更美观
    my $descr = $huawei->description();
    if ( defined $descr && $descr =~ /(V\d{3}[A-Za-z0-9]+)/ ) {

        # 如果有补丁信息，组合版本和补丁信息
        return $patchstr ? ( $1 . " " . $patchstr ) : $1;
    }
    else {
        # 如果没有V\d{3}格式的版本，使用旧方法返回更多信息
        return $huawei->_os_ver_legacy();
    }
}

# 获取华为设备的补丁版本信息
# 补丁基于发布版本，例如：
#   os_ver               hw_patch_version
#   V600R023C10SPC500 -> V600R023HP1501 -> Hot Patch 1501
#   V200R011C10SPC600 -> V200R011SPC102 -> Service Pack Collection 102
#   V200R011C10SPC600 -> V200R011SPH033 -> Special Patch Hotfix 033
#   V200R022C00SPC100 -> V200R022CO0SPC100B189 -> APs are somehow different, this is AP Build 189 - just use B189
#   V200R023C00SPC100 -> V200R023CO0SPH180 -> APs without baseline in patch name, use SPH180
#
# 我们只返回最后一段，如HP1501
sub _os_patch {
    my $huawei = shift;

    # 获取补丁版本信息
    my $patches = $huawei->hw_patch_version();

    # hwPatchTable.hwPatchEntry.hwPatchVersion应该只返回一行（在某个看起来随机的索引处）
    # 但为了安全起见，我们连接多个结果
    my $patchstr = join ' ', map {
        my $s = $_;
        $s =~ s/^V\d{3}R\d{3}//;       # 删除VRP前缀
        $s =~ s/.*?([A-Z]+\d+)$/$1/    # 只使用最后的后缀，跳过AP中的额外位
            ;
        $s;
    } values %$patches;

    return $patchstr;
}

# 获取华为设备的传统操作系统版本
# 从实体MIB或系统描述中提取版本信息
sub _os_ver_legacy {
    my $huawei = shift;

    # 首先尝试从实体MIB获取版本信息
    my $entity_os = $huawei->entity_derived_os_ver();
    if ( defined $entity_os and $entity_os !~ /^\s*$/ ) {
        return $entity_os;
    }

    # 如果实体MIB没有版本信息，从系统描述中提取
    my $descr  = $huawei->description();
    my $os_ver = undef;

    # 使用正则表达式匹配版本格式
    if (defined($descr)
        && $descr =~ /Version\s            # 在Version字符串上开始匹配
                   ([\d\.]+)            # 在1中捕获主版本
                   ,?                   # 可能有逗号
                   \s                   # 总是有空格
                   (?:Release|Feature)? # 如果存在则不捕获段落
                   (?:\(\w+)?           # 如果有括号和型号则不捕获
                   \s                   # 总是有空格
                   (\w+)                # 如果版本的第二部分在2中捕获
                   /xi
        )
    {
        # 如果有第二部分的版本，组合它们
        $os_ver = $2 ? "$1 $2" : $1;
    }

    return $os_ver;
}

# 获取华为设备的MAC地址
# 返回设备的基础MAC地址
sub mac {
    my $huawei = shift;

    return $huawei->b_mac();
}

# 获取需要忽略的接口列表
# 忽略内部回环和控制台接口
sub i_ignore {
    my $huawei  = shift;
    my $partial = shift;

    # 获取接口信息
    my $interfaces = $huawei->interfaces($partial) || {};

    my %i_ignore;

    # 遍历所有接口，查找需要忽略的接口
    foreach my $if ( keys %$interfaces ) {

        # 忽略内部回环和控制台接口（inloopback0、console0等）
        if ( $interfaces->{$if} =~ /\b(inloopback|console)\d*\b/ix ) {
            $i_ignore{$if}++;
        }
    }

    # 返回需要忽略的接口哈希表
    # 键：接口索引，值：忽略标志
    return \%i_ignore;
}

# 获取网桥端口索引映射
# 返回ifIndex和网桥表之间的映射，使用hwL2IfPortIfIndex获得最完整的映射
sub bp_index {
    my $huawei = shift;

    # 获取华为二层接口端口索引
    my $hw_index = $huawei->hw_l2if_port_idx();

    # 如果华为索引可用且有数据，使用华为索引
    return $hw_index
        if ( ref {} eq ref $hw_index and scalar keys %$hw_index );

    # 否则回退到父类的bp_index方法
    return $huawei->SUPER::bp_index();
}

# 获取接口双工设置
# 返回接口当前链路双工的映射
sub i_duplex {
    my $huawei  = shift;
    my $partial = shift;

    # 获取华为以太网双工信息
    my $hw_duplex = $huawei->hw_eth_duplex($partial);

    # 如果华为双工信息可用且有数据，使用华为双工信息
    return $hw_duplex
        if ( ref {} eq ref $hw_duplex and scalar keys %$hw_duplex );

    # 否则回退到父类的i_duplex方法
    return $huawei->SUPER::i_duplex($partial);
}

# 获取接口双工管理设置
# 返回接口管理双工设置的哈希表
sub i_duplex_admin {
    my $huawei  = shift;
    my $partial = shift;

    # 获取华为以太网双工和自动协商信息
    my $hw_duplex_admin = $huawei->hw_eth_duplex($partial) || {};
    my $hw_auto         = $huawei->hw_eth_auto($partial)   || {};

    my %i_duplex_admin;

    # 遍历所有接口，计算双工管理设置
    foreach my $if ( keys %$hw_duplex_admin ) {
        my $duplex = $hw_duplex_admin->{$if};
        next unless defined $duplex;
        my $auto = $hw_auto->{$if} || 'disabled';

        # 根据双工和自动协商设置确定管理状态
        my $string = 'other';
        $string = 'half' if ( $duplex =~ /half/i and $auto =~ /disabled/i );
        $string = 'full' if ( $duplex =~ /full/i and $auto =~ /disabled/i );
        $string = 'auto' if $auto =~ /enabled/i;

        $i_duplex_admin{$if} = $string;
    }

    # 返回接口双工管理设置哈希表
    # 键：接口索引，值：双工管理设置
    return \%i_duplex_admin;
}

sub agg_ports {
    my $huawei = shift;

    # First use proprietary MIB for broader implementation across
    # devices type / os and no xref of hwL2IfPortIfIndex
    my $masters = $huawei->hw_trunk_if_idx();
    my $slaves  = $huawei->hw_trunk_entry();

    my $ret = {};

    if (    ref {} eq ref $masters
        and scalar keys %$masters
        and ref {} eq ref $slaves
        and scalar keys %$slaves )
    {
        foreach my $s ( keys %$slaves ) {
            next if $slaves->{$s} ne 'valid';
            my ( $trunk, $sl_idx ) = split( /\./, $s );
            foreach my $m ( keys %$masters ) {
                next unless $m == $trunk;
                next unless defined $masters->{$m};
                $ret->{$sl_idx} = $masters->{$m};
                last;
            }
        }
        return $ret;
    }

    # If for some reason we don't get the info, try IEEE8023-LAG-MIB
    return $huawei->agg_ports_lag();
}

# The standard IEEE 802.af POWER-ETHERNET-MIB has an index of module.port
# The HUAWEI-POE-MIB only indexes by ifIndex, we need to match the standard
# for so method calls across classes work the same
#
sub peth_port_ifindex {
    my $huawei = shift;

    my $peth_port_status = $huawei->hw_peth_port_status() || {};
    my $peth_port_slot   = $huawei->hw_phy_port_slot()    || {};
    my $i_descr          = $huawei->i_description()       || {};

    my $peth_port_ifindex = {};

    foreach my $i ( keys %$peth_port_status ) {
        my $slot = 0;
        if ( exists $peth_port_slot->{$i}
            && defined $peth_port_slot->{$i} )
        {
            $slot = $peth_port_slot->{$i};
        }
        elsif ( exists $i_descr->{$i}
            && $i_descr->{$i} =~ /(\d+)(?:\/\d+){2,3}$/x )
        {
            $slot = $1;
        }
        $peth_port_ifindex->{"$slot.$i"} = $i;
    }
    return $peth_port_ifindex;
}

sub peth_port_admin {
    my $huawei = shift;

    my $port_admin   = $huawei->hw_peth_port_admin() || {};
    my $port_ifindex = $huawei->peth_port_ifindex()  || {};

    my $peth_port_admin = {};

    foreach my $idx ( keys %$port_ifindex ) {
        my $ifindex = $port_ifindex->{$idx};
        my $admin   = $port_admin->{$ifindex};
        next unless $admin;

        $peth_port_admin->{$idx} = $admin;
    }
    return $peth_port_admin;
}

sub peth_port_status {
    my $huawei = shift;

    my $port_status  = $huawei->hw_peth_port_status() || {};
    my $port_ifindex = $huawei->peth_port_ifindex()   || {};

    my $peth_port_status = {};

    foreach my $idx ( keys %$port_ifindex ) {
        my $ifindex = $port_ifindex->{$idx};
        my $status  = $port_status->{$ifindex};
        next unless $status;

        $peth_port_status->{$idx} = $status;
    }
    return $peth_port_status;
}

sub peth_port_class {
    my $huawei = shift;

    my $port_class   = $huawei->hw_peth_port_class() || {};
    my $port_ifindex = $huawei->peth_port_ifindex()  || {};

    my $peth_port_class = {};

    foreach my $idx ( keys %$port_ifindex ) {
        my $ifindex = $port_ifindex->{$idx};
        my $class   = $port_class->{$ifindex};
        next unless $class;

        $peth_port_class->{$idx} = $class;
    }
    return $peth_port_class;
}

sub peth_port_power {
    my $huawei = shift;

    my $port_power   = $huawei->hw_peth_port_power() || {};
    my $port_ifindex = $huawei->peth_port_ifindex()  || {};

    my $peth_port_power = {};

    foreach my $idx ( keys %$port_ifindex ) {
        my $ifindex = $port_ifindex->{$idx};
        my $power   = $port_power->{$ifindex};
        next unless defined $power;

        $peth_port_power->{$idx} = $power;
    }
    return $peth_port_power;
}

sub peth_port_neg_power {
    my $huawei = shift;

    my $peth_port_status = $huawei->peth_port_status()  || {};
    my $peth_port_class  = $huawei->peth_port_class()   || {};
    my $port_ifindex     = $huawei->peth_port_ifindex() || {};

    my $huaweimax = {
        'class0' => 12950,
        'class1' => 3840,
        'class2' => 6490,
        'class3' => 12950,
        'class4' => 25500
    };

    my $peth_port_neg_power = {};

    foreach my $idx ( keys %$port_ifindex ) {
        if ( $peth_port_status->{$idx} eq 'deliveringPower' ) {
            $peth_port_neg_power->{$idx}
                = $huaweimax->{ $peth_port_class->{$idx} };
        }
    }
    return $peth_port_neg_power;
}

sub fan {
    my $huawei = shift;

    my $fan   = $huawei->hw_fan_descr() || {};
    my $state = $huawei->hw_fan_state() || {};

    if ( scalar keys %$state ) {
        my @messages = ();

        foreach my $k ( keys %$state ) {
            next if $state->{$k} and $state->{$k} eq 'normal';
            my ( $slot, $num ) = split( /\./, $k );
            my $descr = "Slot $slot,Fan $num";
            $descr = $fan->{$k} if ( $fan->{$k} );

            push @messages, "$descr: $state->{$k}";
        }

        push @messages, ( ( scalar keys %$state ) . " fans OK" )
            if scalar @messages == 0;

        return ( join ", ", @messages );
    }
    return;
}

sub ps1_status {
    my $huawei = shift;

    my $pwr_state = $huawei->hw_pwr_state() || {};
    my $pwr_descr = $huawei->hw_pwr_descr() || {};

    my $ret = "";
    my $s   = "";
    foreach my $i ( sort keys %$pwr_state ) {
        my ( $slot, $num ) = split( /\./, $i );
        next unless $num == 1;
        my $descr = "Slot $slot,PS $num";
        $descr = $pwr_descr->{$i} if ( $pwr_descr->{$i} );

        $ret .= $s . $descr . ": " . $pwr_state->{$i};
        $s = ", ";
    }
    return if ( $s eq "" );
    return $ret;
}

sub ps2_status {
    my $huawei = shift;

    my $pwr_state = $huawei->hw_pwr_state() || {};
    my $pwr_descr = $huawei->hw_pwr_descr() || {};

    my $ret = "";
    my $s   = "";
    foreach my $i ( sort keys %$pwr_state ) {
        my ( $slot, $num ) = split( /\./, $i );
        next unless $num == 2;
        my $descr = "Slot $slot,PS $num";
        $descr = $pwr_descr->{$i} if ( $pwr_descr->{$i} );

        $ret .= $s . $descr . ": " . $pwr_state->{$i};
        $s = ", ";
    }
    return if ( $s eq "" );
    return $ret;
}

sub i_mtu {
    my $huawei = shift;

    my $mtus   = $huawei->SUPER::i_mtu()     || {};
    my $frames = $huawei->hw_eth_frame_len() || {};

    foreach my $idx ( keys %$mtus ) {
        my $frame_sz = $frames->{$idx};
        next unless $frame_sz;

        $mtus->{$idx} = $frame_sz;
    }
    return $mtus;
}

sub munge_hw_peth_admin {
    my $admin = shift;

    $admin =~ s/enabled/true/;
    $admin =~ s/disabled/false/;
    return $admin;
}

sub munge_hw_peth_power {
    my $pwr = shift;

    $pwr = $pwr / 1000;
    return sprintf( "%.0f", $pwr );
}

sub munge_hw_peth_class {
    my $pwr = shift;

    return "class$pwr";
}

# The values are from the MIB reference guide
sub munge_hw_peth_status {
    my $pwr = shift;

    # The status is an octet string rather than enum
    # so use regex rather than hash lookup
    $pwr = 'disabled'        if $pwr =~ /Disabled/i;
    $pwr = 'searching'       if $pwr =~ /(Powering|Power-ready|Detecting)/ix;
    $pwr = 'deliveringPower' if $pwr =~ /Powered/i;
    $pwr = 'fault'           if $pwr =~ /fault/i;

    return $pwr;
}

1;

__END__

=head1 NAME

SNMP::Info::Layer3::Huawei - SNMP Interface to Huawei switches and routers.

=head1 AUTHORS

Jeroen van Ingen and Eric Miller

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $huawei = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myrouter',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class      = $huawei->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

Subclass for Huawei switches

=head2 Inherited Classes

=over

=item SNMP::Info::Layer3

=item SNMP::Info::IEEE802dot3ad

=back

=head2 Required MIBs

=over

=item F<HUAWEI-MIB>

=item F<HUAWEI-PORT-MIB>

=item F<HUAWEI-IF-EXT-MIB>

=item F<HUAWEI-L2IF-MIB>

=item F<HUAWEI-POE-MIB>

=item F<HUAWEI-ENTITY-EXTENT-MIB>

=item Inherited Classes' MIBs

See L<SNMP::Info::Layer3> for its own MIB requirements.

See L<SNMP::Info::IEEE802dot3ad> for its own MIB requirements.

=back

=head1 GLOBALS

These are methods that return scalar value from SNMP

=over

=item $huawei->vendor()

Returns 'huawei'.

=item $huawei->os()

Returns 'VRP' if contained in C<sysDescr>, 'huawei' otherwise.

=item $huawei->os_ver()

Returns the software version derived from the C<ENTITY-MIB> or
extracted from C<sysDescr>.

=item $huawei->mac()

Base MAC of the device.

(C<dot1dBaseBridgeAddress>)

=item $huawei->fan()

Return the status of all fans from the F<HUAWEI-ENTITY-EXTENT-MIB>. Returns
a string indicating the number of fans 'OK' or identification of any fan without
a 'normal' operating status

=item $huawei->ps1_status()

Return the status of the first power supply in each chassis or switch from
the F<HUAWEI-ENTITY-EXTENT-MIB>

=item $huawei->ps2_status()

Return the status of the second power supply in each chassis or switch from
the F<HUAWEI-ENTITY-EXTENT-MIB>

=back

=head2 Globals imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3> for details.

=head1 TABLE ENTRIES

These are methods that return tables of information in the form of a reference
to a hash.

=over

=item $huawei->i_duplex()

Returns reference to map of IIDs to current link duplex.

=item $huawei->i_duplex_admin()

Returns reference to hash of IIDs to admin duplex setting.

=back

=head2 POE Slot Table

=over

=item $huawei->peth_power_watts()

The slot's power supply's capacity, in watts.

C<hwPoeSlotMaximumPower>

=item $huawei->peth_power_consumption()

How much power, in watts, this power supply has been committed to
deliver.

C<hwPoeSlotConsumingPower>

=item $huawei->peth_power_threshold()

The threshold (in percent) of consumption required to raise an
alarm.

C<hwPoeSlotPowerUtilizationThreshold>

=back

=head2 Overrides

=over

=item $huawei->i_ignore()

Returns reference to hash.  Increments value of IID if port is to be ignored.

Ignores InLoopback and Console interfaces

=item $huawei->bp_index()

Returns a mapping between C<ifIndex> and the Bridge Table. Uses
C<hwL2IfPortIfIndex> for the most complete mapping and falls back to
C<dot1dBasePortIfIndex> if not available.

=item C<agg_ports>

Returns a HASH reference mapping from slave to master port for each member of
a port bundle on the device. Keys are ifIndex of the slave ports, Values are
ifIndex of the corresponding master ports. Attempts to use C<hwTrunkIfTable>
first and then C<dot3adAggPortListPorts> if that is unavailable.

=item C<i_mtu>

Interface MTU value. Overridden with corresponding frame size entry from
C<hwEthernetJumboframeMaxLength> if one exists.

=back

=head2 Power Port Table

The index of these methods have been normalized to slot.port and values
munged to provide compatibility with the IEEE 802.3af F<POWER-ETHERNET-MIB>
and equivalent L<SNMP::Info::PowerEthernet> methods.

=over

=item $huawei->peth_port_admin()

Administrative status: is this port permitted to deliver power?

=item $huawei->peth_port_status()

Current status: is this port delivering power, searching, disabled, etc?

=item $huawei->peth_port_class()

Device class: if status is delivering power, this represents the 802.3af
class of the device being powered.

=item $huawei->peth_port_power()

Power supplied the port, in milliwatts

=item $huawei->peth_port_ifindex()

Returns an index of slot.port to an C<ifIndex>. Slot defaults to zero
meaning chassis or box if there is no C<ifIndex> to slot mapping available in
C<hwPhysicalPortInSlot>. Mapping the index to slot.port is a normalization
function to provide compatibility with the IEEE 802.3af F<POWER-ETHERNET-MIB>.

=item $huawei->peth_port_neg_power()

The power, in milliwatts, that has been committed to this port.
This value is derived from the 802.3af class of the device being
powered.

=back

=head2 Table Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3> for details.

=head2 Table Methods imported from SNMP::Info::IEEE802dot3ad

See documentation in L<SNMP::Info::IEEE802dot3ad> for details.

=head1 Data Munging Callback Subroutines

=over

=item $huawei->munge_hw_peth_admin()

Normalizes C<hwPoePortEnable> values to 'true' or 'false'.

=item $huawei->munge_hw_peth_class()

Normalizes C<hwPoePortPdClass> values by prepending 'class'.

=item $huawei->munge_hw_peth_power()

Converts and rounds to a whole number milliwatts to watts.

=item $huawei->munge_hw_peth_status()

Normalizes C<hwPoePortPowerStatus> values to those that would be returned by
the the IEEE 802.3af F<POWER-ETHERNET-MIB>.

=back

=cut
