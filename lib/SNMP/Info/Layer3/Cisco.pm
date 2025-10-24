# SNMP::Info::Layer3::Cisco - Cisco三层设备SNMP接口模块
#
# 本模块提供对Cisco IOS路由器和交换机的SNMP信息获取功能
# 支持L3和L2+L3混合设备的网络管理
#
# Copyright (c) 2008 Max Baker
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

package SNMP::Info::Layer3::Cisco;

use strict;
use warnings;
use Exporter;

# 导入Cisco相关的功能模块
use SNMP::Info::CiscoBGP;              # BGP协议支持
use SNMP::Info::CiscoVTP;              # VTP协议支持
use SNMP::Info::CDP;                   # CDP发现协议支持
use SNMP::Info::CiscoStats;            # Cisco统计信息
use SNMP::Info::CiscoRTT;              # 往返时间统计
use SNMP::Info::CiscoQOS;              # 服务质量支持
use SNMP::Info::CiscoConfig;           # 配置管理
use SNMP::Info::CiscoPower;            # 电源管理
use SNMP::Info::CiscoStpExtensions;    # STP扩展功能
use SNMP::Info::Layer3;                # 基础三层功能

# 定义继承关系，继承多个Cisco功能模块
@SNMP::Info::Layer3::Cisco::ISA = qw/
    SNMP::Info::CiscoBGP
    SNMP::Info::CiscoVTP
    SNMP::Info::CDP
    SNMP::Info::CiscoStats SNMP::Info::CiscoRTT
    SNMP::Info::CiscoQOS SNMP::Info::CiscoConfig
    SNMP::Info::CiscoPower SNMP::Info::CiscoStpExtensions
    SNMP::Info::Layer3
    Exporter/;
@SNMP::Info::Layer3::Cisco::EXPORT_OK = qw//;

our ( $VERSION, %GLOBALS, %MIBS, %FUNCS, %MUNGE );

$VERSION = '3.974000';

# 定义所需的MIB信息，合并所有继承模块的MIB
%MIBS = (
    %SNMP::Info::Layer3::MIBS,             %SNMP::Info::CiscoBGP::MIBS,
    %SNMP::Info::CiscoStpExtensions::MIBS, %SNMP::Info::CiscoPower::MIBS,
    %SNMP::Info::CiscoConfig::MIBS,        %SNMP::Info::CiscoQOS::MIBS,
    %SNMP::Info::CiscoRTT::MIBS,           %SNMP::Info::CiscoStats::MIBS,
    %SNMP::Info::CDP::MIBS,                %SNMP::Info::CiscoVTP::MIBS,
    'CISCO-EIGRP-MIB' => 'cEigrpAsRouterId',    # EIGRP路由协议MIB
);

# 定义全局变量映射，合并所有继承模块的全局变量
%GLOBALS = (
    %SNMP::Info::Layer3::GLOBALS,
    %SNMP::Info::CiscoBGP::GLOBALS,
    %SNMP::Info::CiscoStpExtensions::GLOBALS,
    %SNMP::Info::CiscoPower::GLOBALS,
    %SNMP::Info::CiscoConfig::GLOBALS,
    %SNMP::Info::CiscoQOS::GLOBALS,
    %SNMP::Info::CiscoRTT::GLOBALS,
    %SNMP::Info::CiscoStats::GLOBALS,
    %SNMP::Info::CDP::GLOBALS,
    %SNMP::Info::CiscoVTP::GLOBALS,
    'eigrp_id' => 'cEigrpAsRouterId',    # EIGRP自治系统路由器ID
);

# 定义函数映射，合并所有继承模块的函数
%FUNCS = (
    %SNMP::Info::Layer3::FUNCS,
    %SNMP::Info::CiscoBGP::FUNCS,
    %SNMP::Info::CiscoStpExtensions::FUNCS,
    %SNMP::Info::CiscoPower::FUNCS,
    %SNMP::Info::CiscoConfig::FUNCS,
    %SNMP::Info::CiscoQOS::FUNCS,
    %SNMP::Info::CiscoRTT::FUNCS,
    %SNMP::Info::CiscoStats::FUNCS,
    %SNMP::Info::CDP::FUNCS,
    %SNMP::Info::CiscoVTP::FUNCS,

    # CISCO-EIGRP-MIB::cEigrpPeerTable - EIGRP对等体表
    'c_eigrp_peer_types' => 'cEigrpPeerAddrType',    # EIGRP对等体地址类型
    'c_eigrp_peers'      => 'cEigrpPeerAddr',        # EIGRP对等体地址
);

# 定义数据转换函数映射，合并所有继承模块的转换函数
%MUNGE = (
    %SNMP::Info::Layer3::MUNGE,             %SNMP::Info::CiscoBGP::MUNGE,
    %SNMP::Info::CiscoStpExtensions::MUNGE, %SNMP::Info::CiscoPower::MUNGE,
    %SNMP::Info::CiscoConfig::MUNGE,        %SNMP::Info::CiscoQOS::MUNGE,
    %SNMP::Info::CiscoRTT::MUNGE,           %SNMP::Info::CiscoStats::MUNGE,
    %SNMP::Info::CDP::MUNGE,                %SNMP::Info::CiscoVTP::MUNGE,
);

# 获取接口VLAN信息
# 父类的i_vlan方法已经足够好，这里是为了捕获CiscoVTP未捕获的点分VLAN子接口
# 处理Cisco设备上的VLAN子接口，如Ethernet0.101这样的接口
sub i_vlan {
    my $cisco   = shift;
    my $partial = shift;

    # 获取接口相关信息
    # i_type: 接口类型（l2vlan, 135等）
    # i_descr: 接口描述信息
    # i_vlan: 从父类获取的VLAN信息
    my $i_type  = $cisco->i_type($partial);
    my $i_descr = $cisco->i_description($partial);
    my $i_vlan  = $cisco->SUPER::i_vlan($partial);

    # 遍历所有接口描述，查找VLAN子接口
    foreach my $idx ( keys %$i_descr ) {

        # 跳过没有类型信息的接口
        next unless $i_type->{$idx};

        # 只处理特定的接口类型：
        # - l2vlan: 二层VLAN接口
        # - 135: Cisco特定的VLAN接口类型
        # 且该接口的VLAN信息尚未定义
        next
            unless (
            ( $i_type->{$idx} eq 'l2vlan' or $i_type->{$idx} eq '135' )
            and !defined $i_vlan->{$idx} );

        # 匹配接口描述中的VLAN ID
        # 格式1: "Ethernet0.101" -> 提取VLAN ID 101
        if ( $i_descr->{$idx} =~ /\.(\d+)$/ ) {
            $i_vlan->{$idx} = $1;
        }

        # 格式2: "Ethernet0.101-802.1Q vLAN subif" -> 提取VLAN ID 101
        # 这种格式通常出现在802.1Q VLAN子接口中
        elsif ( $i_descr->{$idx} =~ /\.(\d+)-/ ) {
            $i_vlan->{$idx} = $1;
        }
    }

    # 返回更新后的VLAN信息哈希表
    # 键：接口索引，值：VLAN ID
    return $i_vlan;
}

# 检查Cisco设备是否需要基于社区的索引
# 某些Cisco设备在VTP环境中需要使用基于社区的索引来正确访问SNMP数据
sub cisco_comm_indexing {
    my $cisco = shift;

    # 获取VTP版本信息
    # VTP (VLAN Trunking Protocol) 是Cisco的VLAN管理协议
    # 如果设备支持VTP，通常需要特殊的索引方式
    my $vtp = $cisco->vtp_version() || '0';

    # 如果VTP版本存在且不为0，说明设备需要基于社区的索引
    # 返回1表示需要，返回0表示不需要
    return $vtp ? 1 : 0;
}

# 获取EIGRP对等体信息
# 返回EIGRP邻居路由器的IP地址信息
sub eigrp_peers {
    my $cisco = shift;

    # 获取EIGRP对等体地址和类型信息
    # c_eigrp_peers: 对等体地址表
    # c_eigrp_peer_types: 对等体地址类型表
    my $peers = $cisco->c_eigrp_peers()      || {};
    my $types = $cisco->c_eigrp_peer_types() || {};

    my %eigrp_peers;

    # 遍历所有EIGRP对等体条目
    foreach my $idx ( keys %$peers ) {

        # 获取对等体地址类型（IPv4/IPv6等）
        my $type = $types->{$idx};
        next unless $type;    # 跳过没有类型信息的条目

        # 获取对等体IP地址
        my $peer = $peers->{$idx};
        next unless $peer;    # 跳过没有地址信息的条目

        # 尝试使用NetAddr::IP::Lite创建IP地址对象
        # 这样可以验证IP地址格式的正确性
        my $ip = NetAddr::IP::Lite->new($peer);

        if ($ip) {

            # 如果成功创建IP对象，说明地址格式正确
            # 使用IP对象的标准化地址格式
            $eigrp_peers{$idx} = $ip->addr;
        }
        elsif ( $type eq 'ipv4' ) {

            # 如果是IPv4类型但无法创建IP对象
            # 使用munge_ip函数进行地址格式转换和验证
            $eigrp_peers{$idx} = SNMP::Info::munge_ip($peer);
        }

        # 其他类型的地址暂时跳过
        next;
    }

    # 返回EIGRP对等体地址哈希表
    # 键：对等体索引，值：对等体IP地址
    return \%eigrp_peers;
}

1;
__END__

=head1 NAME

SNMP::Info::Layer3::Cisco - SNMP Interface to L3 and L2+L3 IOS Cisco Device
that are not covered in other classes and the base L3 Cisco class for other
device specific L3 Cisco classes.


=head1 AUTHOR

Max Baker

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $cisco = new SNMP::Info(
                        AutoSpecify => 1,
                        Debug       => 1,
                        # These arguments are passed directly to SNMP::Session
                        DestHost    => 'myswitch',
                        Community   => 'public',
                        Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class      = $cisco->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

Subclass for Generic Cisco Routers running IOS and the base L3 Cisco class
for other device specific L3 Cisco classes.

=head2 Inherited Classes

=over

=item SNMP::Info::CiscoVTP

=item SNMP::Info::CDP

=item SNMP::Info::CiscoStats

=item SNMP::Info::CiscoRTT

=item SNMP::Info::CiscoQOS

=item SNMP::Info::CiscoConfig

=item SNMP::Info::CiscoPower

=item SNMP::Info::CiscoStpExtensions

=item SNMP::Info::Layer3

=back

=head2 Required MIBs

=over

=item F<CISCO-EIGRP-MIB>

=item Inherited Classes' MIBs

See L<SNMP::Info::CiscoVTP/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::CDP/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::CiscoStats/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::CiscoRTT/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::CiscoQOS/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::CiscoConfig/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::CiscoPower/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::CiscoStpExtensions/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::Layer3/"Required MIBs"> for its own MIB requirements.

=back

=head1 GLOBALS

These are methods that return scalar value from SNMP

=over

=item $cisco->eigrp_id()

(C<cEigrpAsRouterId>)

=item $switch->cisco_comm_indexing()

Returns 1 when the device is likely to need vlan indexing.
Determined by checking C<vtpVersion>.

=back

=head2 Global Methods imported from SNMP::Info::CiscoVTP

See documentation in L<SNMP::Info::CiscoVTP/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::CDP

See documentation in L<SNMP::Info::CDP/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::CiscoStats

See documentation in L<SNMP::Info::CiscoStats/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::CiscoRTT

See documentation in L<SNMP::Info::CiscoRTT/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::CiscoQOS

See documentation in L<SNMP::Info::CiscoQOS/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::CiscoConfig

See documentation in L<SNMP::Info::CiscoConfig/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::CiscoPower

See documentation in L<SNMP::Info::CiscoPower/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::CiscoStpExtensions

See documentation in L<SNMP::Info::CiscoStpExtensions/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"GLOBALS"> for details.

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=over

=item $cisco->eigrp_peers()

Returns EIGRP peer IP addresses

(C<cEigrpPeerAddr>)

=item $cisco->i_vlan()

Returns a mapping between C<ifIndex> and the PVID or default VLAN.

=back

=head2 Table Methods imported from SNMP::Info::CiscoVTP

See documentation in L<SNMP::Info::CiscoVTP/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::CDP

See documentation in L<SNMP::Info::CDP/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::CiscoStats

See documentation in L<SNMP::Info::CiscoStats/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::CiscoRTT

See documentation in L<SNMP::Info::CiscoRTT/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::CiscoQOS

See documentation in L<SNMP::Info::CiscoQOS/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::CiscoConfig

See documentation in L<SNMP::Info::CiscoConfig/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::CiscoPower

See documentation in L<SNMP::Info::CiscoPower/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::CiscoStpExtensions

See documentation in L<SNMP::Info::CiscoStpExtensions/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"TABLE METHODS"> for details.

=cut
