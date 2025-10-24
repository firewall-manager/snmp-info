# SNMP::Info::CiscoStpExtensions
#
# Copyright (c)2009 Carlos Vicente
# All rights reserved.
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
#
#     * Redistributions of source code must retain the above copyright notice,
#       this list of conditions and the following disclaimer.
#     * Redistributions in binary form must reproduce the above copyright notice,
#       this list of conditions and the following disclaimer in the documentation
#       and/or other materials provided with the distribution.
#     * Neither the name of the author nor the
#       names of its contributors may be used to endorse or promote products
#       derived from this software without specific prior written permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
# ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
# WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
# DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE LIABLE FOR
# ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
# (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
# LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON
# ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
# (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
# SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

package SNMP::Info::CiscoStpExtensions;

# Cisco STP扩展模块 - 提供对CISCO-STP-EXTENSIONS-MIB的SNMP接口
# 用于获取Cisco设备的生成树协议扩展信息，包括MST、RootGuard、LoopGuard等

use strict;
use warnings;
use Exporter;
use SNMP::Info;
use SNMP::Info::Bridge;

our ( $VERSION, $DEBUG, %MIBS, %FUNCS, %GLOBALS, %MUNGE, %PORTSTAT, $INIT );

$VERSION = '3.974000';

@SNMP::Info::CiscoStpExtensions::ISA
    = qw/SNMP::Info::Bridge SNMP::Info Exporter/;
@SNMP::Info::CiscoStpExtensions::EXPORT_OK = qw//;

# MIB模块定义 - Cisco STP扩展相关的MIB模块
%MIBS = (
    %SNMP::Info::Bridge::MIBS,                               # 基础网桥MIB
    'CISCO-STP-EXTENSIONS-MIB' => 'stpxSpanningTreeType',    # Cisco STP扩展MIB
);

# 全局变量定义 - Cisco STP扩展的全局SNMP对象
%GLOBALS = (
    %SNMP::Info::Bridge::GLOBALS,                                  # 基础网桥全局变量
    'stpx_mst_config_digest' => 'stpxSMSTConfigDigest',            # MST配置摘要
    'stpx_mst_region_name'   => 'stpxMSTRegionName',               # MST区域名称
    'stpx_mst_region_rev'    => 'stpxSMSTRegionRevision',          # MST区域修订版本
    'stpx_stp_type'          => 'stpxSpanningTreeType',            # STP类型
    'stpx_bpduguard_enable'  => 'stpxFastStartBpduGuardEnable',    # BPDU守护启用
    'stpx_bpdufilter_enable' => 'stpxFastStartBpduFilterEnable',   # BPDU过滤启用
    'stpx_faststart_default' => 'stpxFastStartGlobalDefaultMode',  # 快速启动默认模式
);

# 功能函数定义 - Cisco STP扩展相关的SNMP查询函数
%FUNCS = (
    %SNMP::Info::Bridge::FUNCS,                                    # 基础网桥功能函数
    'stpx_rootguard_enabled' => 'stpxRootGuardConfigEnabled',  # RootGuard启用状态
    'stpx_loopguard_enabled' => 'stpxLoopGuardConfigEnabled',  # LoopGuard启用状态
    'stpx_faststart_enabled' => 'stpxFastStartPortEnable',     # 快速启动启用状态
    'stpx_faststart_operational' => 'stpxFastStartPortMode',    # 快速启动操作模式
    'stpx_port_bpduguard_mode'   =>
        'stpxFastStartPortBpduGuardMode',                       # 端口BPDU守护模式
    'stpx_port_bpdufilter_mode' =>
        'stpxFastStartPortBpduFilterMode',                      # 端口BPDU过滤模式
    'stpx_smst_root' => 'stpxSMSTInstanceCISTRegionalRoot',    # SMST实例CIST区域根
    'stpx_smst_vlans_mapped_1k2k' =>
        'stpxSMSTInstanceVlansMapped1k2k',    # SMST VLAN映射1k-2k
    'stpx_smst_vlans_mapped_3k4k' =>
        'stpxSMSTInstanceVlansMapped3k4k',    # SMST VLAN映射3k-4k
);

# 数据转换函数定义 - Cisco STP扩展的数据格式化函数
%MUNGE = (
    %SNMP::Info::Bridge::MUNGE,                       # 基础网桥数据转换函数
    'stpx_mst_config_digest' =>
        \&SNMP::Info::CiscoStpExtensions::oct2str,    # MST配置摘要转换
);

# STP版本获取方法 - 通过标准方法报告STP版本
sub stp_ver {
    my $self    = shift;                              # STP扩展对象
    my $stp_ver = $self->SUPER::stp_ver();            # 调用父类方法获取STP版本
    if ( !defined($stp_ver) || $stp_ver eq 'unknown' ) {
        if ( defined $self->stpx_stp_type() ) {
            $stp_ver = $self->stpx_stp_type();        # 使用Cisco STP类型
        }
    }
    return $stp_ver;
}

# MST配置摘要获取方法 - 获取多生成树配置摘要
sub mst_config_digest {
    my $self = shift;                        # STP扩展对象
    return $self->stpx_mst_config_digest;    # 返回MST配置摘要
}

# MST区域名称获取方法 - 获取多生成树区域名称
sub mst_region_name {
    my $self = shift;                        # STP扩展对象
    return $self->stpx_mst_region_name;      # 返回MST区域名称
}

# MST区域修订版本获取方法 - 获取多生成树区域修订版本
sub mst_region_rev {
    my $self = shift;                        # STP扩展对象
    return $self->stpx_mst_region_rev;       # 返回MST区域修订版本
}

# MST VLAN到实例映射方法 - 获取VLAN到MST实例的映射关系
sub mst_vlan2instance {
    my $self = shift;                        # STP扩展对象

    # 获取MST VLAN到实例映射
    my $m1k2k = $self->stpx_smst_vlans_mapped_1k2k;    # 1k-2k VLAN映射
    my $m3k4k = $self->stpx_smst_vlans_mapped_3k4k;    # 3k-4k VLAN映射

    # 获取VLAN列表
    my $vlan_membership = $self->i_vlan_membership;    # VLAN成员关系
    my @vlans;
    foreach my $iid ( keys %$vlan_membership ) {
        if ( my $vm = $vlan_membership->{$iid} ) {
            foreach my $vid (@$vm) {
                push @vlans, $vid;    # 收集所有VLAN ID
            }
        }
    }
    my %res;
    foreach my $vlan (@vlans) {
        if ( $vlan < 2048 ) {

            # 处理1k-2k范围的VLAN
            foreach my $inst ( keys %$m1k2k ) {
                my $list = $m1k2k->{$inst};
                my $vlanlist
                    = [ split( //, unpack( "B*", $list ) ) ];    # 解包二进制数据
                if ( @$vlanlist[$vlan] ) {
                    $res{$vlan} = $inst;    # 设置VLAN到实例的映射
                    last;
                }
            }
        }
        else {
            # 处理3k-4k范围的VLAN
            foreach my $inst ( keys %$m3k4k ) {
                my $list = $m3k4k->{$inst};
                my $vlanlist
                    = [ split( //, unpack( "B*", $list ) ) ];    # 解包二进制数据
                if ( @$vlanlist[ $vlan - 2048 ] ) {
                    $res{$vlan} = $inst;    # 设置VLAN到实例的映射
                    last;
                }
            }
        }
    }
    return \%res;    # 返回VLAN到实例的映射哈希
}

# 接口RootGuard启用状态方法 - 获取接口的RootGuard启用状态
sub i_rootguard_enabled {
    my $self    = shift;    # STP扩展对象
    my $partial = shift;    # 部分查询标志

    my $rg_enabled = $self->stpx_rootguard_enabled();    # 获取RootGuard启用状态
    my $bp_index   = $self->bp_index($partial);          # 获取网桥端口索引

    my %res;
    foreach my $index ( keys %$rg_enabled ) {
        my $enabled = $rg_enabled->{$index};    # 获取启用状态
        my $iid     = $bp_index->{$index};      # 获取接口索引
        next unless defined $iid;
        next unless defined $enabled;
        $res{$iid} = $enabled;                  # 设置接口的RootGuard状态
    }
    return \%res;                               # 返回接口RootGuard状态哈希
}

# 接口LoopGuard启用状态方法 - 获取接口的LoopGuard启用状态
sub i_loopguard_enabled {
    my $self    = shift;                        # STP扩展对象
    my $partial = shift;                        # 部分查询标志

    my $lg_enabled = $self->stpx_loopguard_enabled();    # 获取LoopGuard启用状态
    my $bp_index   = $self->bp_index($partial);          # 获取网桥端口索引

    my %res;
    foreach my $index ( keys %$lg_enabled ) {
        my $enabled = $lg_enabled->{$index};    # 获取启用状态
        my $iid     = $bp_index->{$index};      # 获取接口索引
        next unless defined $iid;
        next unless defined $enabled;
        $res{$iid} = $enabled;                  # 设置接口的LoopGuard状态
    }
    return \%res;                               # 返回接口LoopGuard状态哈希
}

# 接口BPDU守护启用状态方法 - 获取接口的BPDU守护启用状态
sub i_bpduguard_enabled {
    my $self    = shift;                        # STP扩展对象
    my $partial = shift;                        # 部分查询标志

    my $bpdugm_default = $self->stpx_bpduguard_enable();       # 获取BPDU守护默认状态
    my $bp_index       = $self->bp_index($partial);            # 获取网桥端口索引
    my $bpdugm         = $self->stpx_port_bpduguard_mode();    # 获取端口BPDU守护模式

    my %res;
    foreach my $index ( keys %$bpdugm ) {
        my $mode = $bpdugm->{$index};                          # 获取端口模式
        my $iid  = $bp_index->{$index};                        # 获取接口索引
        next unless defined $iid;
        next unless defined $mode;
        if ( $mode eq 'default' ) {
            $res{$iid} = $bpdugm_default;                      # 使用默认状态
        }
        else {
            $res{$iid} = $mode;                                # 使用端口特定模式
        }
    }
    return \%res;    # 返回接口BPDU守护状态哈希
}

# 接口BPDU过滤启用状态方法 - 获取接口的BPDU过滤启用状态
sub i_bpdufilter_enabled {
    my $self    = shift;    # STP扩展对象
    my $partial = shift;    # 部分查询标志

    my $bpdufm_default = $self->stpx_bpdufilter_enable();       # 获取BPDU过滤默认状态
    my $bp_index       = $self->bp_index($partial);             # 获取网桥端口索引
    my $bpdufm         = $self->stpx_port_bpdufilter_mode();    # 获取端口BPDU过滤模式

    my %res;
    foreach my $index ( keys %$bpdufm ) {
        my $mode = $bpdufm->{$index};                           # 获取端口模式
        my $iid  = $bp_index->{$index};                         # 获取接口索引
        next unless defined $iid;
        next unless defined $mode;
        if ( $mode eq 'default' ) {
            $res{$iid} = $bpdufm_default;                       # 使用默认状态
        }
        else {
            $res{$iid} = $mode;                                 # 使用端口特定模式
        }
    }
    return \%res;    # 返回接口BPDU过滤状态哈希
}

# 接口快速启动启用状态方法 - 获取接口的快速启动（PortFast）启用状态
sub i_faststart_enabled {
    my $self    = shift;    # STP扩展对象
    my $partial = shift;    # 部分查询标志

    my $faststart_default = $self->stpx_faststart_default();      # 获取快速启动默认状态
    my $bp_index          = $self->bp_index($partial);            # 获取网桥端口索引
    my $faststart         = $self->stpx_faststart_enabled();      # 获取快速启动启用状态
    my $faststart_oper    = $self->stpx_faststart_operational();  # 获取快速启动操作状态

    my %res;

    # stpxFastStartPortEnable已被弃用，推荐使用stpxFastStartPortMode
    # 参见 https://github.com/netdisco/netdisco/issues/12
    foreach my $index ( keys %$faststart, keys %$faststart_oper ) {
        my $mode
            = $faststart_oper->{$index} || $faststart->{$index};    # 优先使用操作状态
        my $iid = $bp_index->{$index};                              # 获取接口索引
        next unless defined $iid;
        next unless defined $mode;
        if ( $mode eq 'default' ) {
            $res{$iid} = $faststart_default;                        # 使用默认状态
        }
        else {
            $res{$iid} = $mode;                                     # 使用端口特定模式
        }
        $res{$iid} = 'enable'  if $res{$iid} eq 'true';             # 转换布尔值
        $res{$iid} = 'disable' if $res{$iid} eq 'false';            # 转换布尔值
        $res{$iid} = 1 if $res{$iid} =~ m/enable/i;    # 启用（包括enableForTrunk）
        $res{$iid} = 0 if $res{$iid} eq 'disable';     # 禁用
    }
    return \%res;                                      # 返回接口快速启动状态哈希
}

# 八进制转字符串方法 - 将八进制数据转换为十六进制字符串
sub oct2str {
    my ($v) = @_;                                      # 输入八进制数据
    return sprintf( '%s', unpack( 'H*', $v ) );        # 解包为十六进制字符串
}

1;
__END__

=head1 NAME

SNMP::Info::CiscoStpExtensions - SNMP Interface to C<CISCO-STP-EXTENSIONS-MIB>

=head1 AUTHOR

Carlos Vicente

=head1 SYNOPSIS

   my $stpx = new SNMP::Info(
                         AutoSpecify => 1,
                         Debug       => 1,
                         DestHost    => 'myswitch',
                         Community   => 'public',
                         Version     => 2
                       )

   or die "Can't connect to DestHost.\n";

   my $class = $stpx->class();
   print " Using device sub class : $class\n";

=head1 DESCRIPTION

Create or use a subclass of SNMP::Info that inherits this class.  Do not use
directly.

For debugging you can call new() directly as you would in SNMP::Info

 my $stpx = new SNMP::Info::CiscoStpExtensions(...);

=head2 Inherited Classes

=over

=item SNMP::Info

=item SNMP::Info::Bridge

=back

=head2 Required MIBs

=over

=item F<CISCO-STP-EXTENSIONS-MIB>

=back

=head1 GLOBALS

These are methods that return scalar values from SNMP

=over

=item $stpx->stp_ver()

Returns the particular STP version running on this device.
Meant to override SNMP::Info::Brigde::stp_ver()

Values: C<pvstPlus>, C<mistp>, C<mistpPvstPlus>, C<mst>, C<rapidPvstPlus>

(C<stpxSpanningTreeType>)

=back

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=over

=item $stpx->mst_config_digest()

Returns the Multiple Spanning Tree (MST) configuration digest

(C<stpxSMSTConfigDigest>)

=item $stpx->mst_region_name()

Returns the Multiple Spanning Tree (MST) region name

(C<stpxMSTRegionName>)

=item $stpx->mst_region_rev()

Returns the Multiple Spanning Tree (MST) region name

(C<stpxSMSTRegionRevision>)

=item $stpx->mst_vlan2instance()

Returns the mapping of vlan to MST instance in the form of a hash reference
with key = VLAN id, value = STP instance

=item $stpx->i_rootguard_enabled()

Returns 1 or 0 depending on whether C<RootGuard> is enabled on a given port.
Format is a hash reference with key = C<ifIndex>, value = [1|0]

(C<stpxRootGuardConfigEnabled>)

=item $stpx->i_loopguard_enabled()

Returns 1 or 0 depending on whether C<LoopGuard> is enabled on a given port.
Format is a hash reference with key = C<ifIndex>, value = [1|0]

(C<stpxLoopGuardConfigEnabled>)

=item $stpx->i_bpduguard_enabled()

Returns 1 or 0 depending on whether C<BpduGuard> is enabled on a given port.
Format is a hash reference with key = C<ifIndex>, value = [1|0]

(C<stpxFastStartPortBpduGuardMode>)

=item $stpx->i_bpdufilter_enabled()

Returns 1 or 0 depending on whether C<BpduFilter> is enabled on a given port.
Format is a hash reference with key = C<ifIndex>, value = [1|0]

(C<stpxFastStartBpduFilterEnable>)

=item $stpx->i_faststart_enabled()

Returns 1 or 0 depending on whether FastStart (aka PortFast) is enabled on a
given port.  Format is a hash reference with key = C<ifIndex>, value = [1|0]

(C<stpxFastStartPortEnable> and C<stpxFastStartPortMode>)

=back

=head1 MUNGES

=over

=item oct2str()

Unpacks H* into a string

=back

=cut
