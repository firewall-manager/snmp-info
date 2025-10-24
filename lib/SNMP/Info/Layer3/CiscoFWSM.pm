# SNMP::Info::Layer3::CiscoFWSM - Cisco防火墙服务模块SNMP接口
#
# 本模块提供对Cisco FWSM（防火墙服务模块）的SNMP信息获取功能
# 支持Catalyst 6500系列交换机中的防火墙模块管理
#
# Copyright (c) 2010 Brian De Wolf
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

package SNMP::Info::Layer3::CiscoFWSM;

use strict;
use warnings;
use Exporter;

# 导入Cisco FWSM相关的功能模块
use SNMP::Info::CiscoStats;    # Cisco统计信息
use SNMP::Info::Layer3;        # 基础三层功能

@SNMP::Info::Layer3::CiscoFWSM::ISA = qw/SNMP::Info::CiscoStats
    SNMP::Info::Layer3
    Exporter/;
@SNMP::Info::Layer3::CiscoFWSM::EXPORT_OK = qw//;

our ( $VERSION, %GLOBALS, %MIBS, %FUNCS, %MUNGE );

$VERSION = '3.974000';

# 定义所需的MIB信息，合并基础三层MIB和Cisco统计MIB
%MIBS = ( %SNMP::Info::Layer3::MIBS, %SNMP::Info::CiscoStats::MIBS, );

# 定义全局变量映射，合并基础三层全局变量和Cisco统计全局变量
%GLOBALS
    = ( %SNMP::Info::Layer3::GLOBALS, %SNMP::Info::CiscoStats::GLOBALS, );

%FUNCS = ( %SNMP::Info::Layer3::FUNCS, %SNMP::Info::CiscoStats::FUNCS, );

%MUNGE = ( %SNMP::Info::Layer3::MUNGE, %SNMP::Info::CiscoStats::MUNGE, );

# 对于FWSM设备，ipNetToPhysicalPhysAddress表的格式为：
# $ifindex.$inetaddresstype.$proto.$ip_address -> $mac_address
#
# 使用ipNetToPhysicalPhysAddress的输出，我们可以模拟其他函数
# 这与at_*函数返回的格式不完全匹配，所以需要进行转换

# 获取地址到物理地址的映射
# 将FWSM的地址表格式转换为标准格式
sub at_paddr {
    my ($fwsm)    = shift;
    my ($partial) = shift;

    # 获取网络到物理地址的映射表
    # n2p_paddr返回FWSM格式的地址表
    my $paddrs   = $fwsm->n2p_paddr($partial);
    my $n_paddrs = {};

    # 遍历所有地址条目
    foreach my $key ( keys %$paddrs ) {
        my $paddr = $paddrs->{$key};

        # 解析OID获取地址信息
        # 格式：接口索引.地址类型.协议.IP地址
        my @parts = split /\./, $key;
        my ( $ifindex, $addrtype, $proto ) = splice @parts, 0, 3;
        my $ip = join ".", @parts;

        # 只处理IPv4地址（协议类型4）
        # at_paddr函数不支持非IPv4地址
        next if ( $proto != 4 );

        # 重新格式化键为：接口索引.IP地址
        # 值保持为MAC地址
        $n_paddrs->{"$ifindex.$ip"} = $paddr;
    }

    # 返回转换后的地址映射表
    return $n_paddrs;
}

# 获取网络地址映射
# 从FWSM地址表中提取网络地址信息
sub at_netaddr {
    my ($fwsm)    = shift;
    my ($partial) = shift;

    # 获取网络到物理地址的映射表
    my $paddrs = $fwsm->n2p_paddr($partial);

    my $netaddrs = {};

    # 遍历所有地址条目
    foreach my $key ( keys %$paddrs ) {
        my $paddr = $paddrs->{$key};

        # 解析OID获取地址信息
        # 格式：接口索引.地址类型.协议.IP地址
        my @parts = split /\./, $key;
        my ( $ifindex, $addrtype, $proto ) = splice @parts, 0, 3;
        my $ip = join ".", @parts;

        # 只处理IPv4地址（协议类型4）
        # at_netaddr函数不支持非IPv4地址
        next if ( $proto != 4 );

        # 创建网络地址映射
        # 键：接口索引.IP地址，值：IP地址
        $netaddrs->{"$ifindex.$ip"} = $ip;
    }

    # 返回网络地址映射表
    return $netaddrs;
}

# 获取接口地址映射
# 从FWSM地址表中提取接口地址信息
sub at_ifaddr {
    my ($fwsm)    = shift;
    my ($partial) = shift;

    # 获取网络到物理地址的映射表
    my $paddrs = $fwsm->n2p_paddr($partial);

    my $ifaddrs = {};

    # 遍历所有地址条目
    foreach my $key ( keys %$paddrs ) {
        my $paddr = $paddrs->{$key};

        # 解析OID获取地址信息
        # 格式：接口索引.地址类型.协议.IP地址
        my @parts = split /\./, $key;
        my ( $ifindex, $addrtype, $proto ) = splice @parts, 0, 3;
        my $ip = join ".", @parts;

        # 只处理IPv4地址（协议类型4）
        # at_ifaddr函数不支持非IPv4地址
        next if ( $proto != 4 );

        # 创建接口地址映射
        # 键：接口索引.IP地址，值：IP地址
        $ifaddrs->{"$ifindex.$ip"} = $ip;
    }

    # 返回接口地址映射表
    return $ifaddrs;
}

1;
__END__

=head1 NAME

SNMP::Info::Layer3::CiscoFWSM - SNMP Interface to Firewall Services Modules
for features not covered elsewhere.

=head1 AUTHOR

Brian De Wolf

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $fwsm = new SNMP::Info(
						AutoSpecify => 1,
						Debug       => 1,
						# These arguments are passed directly to SNMP::Session
						DestHost    => 'myswitch',
						Community   => 'public',
						Version     => 2
						)
	or die "Can't connect to DestHost.\n";

 my $class      = $fwsm->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

Subclass for Cisco Firewall Services Modules

=head2 Inherited Classes

=over

=item SNMP::Info::CiscoStats

=item SNMP::Info::Layer3

=back

=head2 Required MIBs

=over

=item Inherited Classes' MIBs

See L<SNMP::Info::CiscoStats/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::Layer3/"Required MIBs"> for its own MIB requirements.

=back

=head1 GLOBALS

=head2 Globals imported from SNMP::Info::CiscoStats

See documentation in L<SNMP::Info::CiscoStats/"GLOBALS"> for details.

=head2 Global Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"GLOBALS"> for details.

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=head2 Overrides

=over

=item $fwsm->at_paddr()

This function derives the at_paddr information from the n2p_paddr() table as
the MIB to provide that information isn't supported on FWSM.

=item $fwsm->at_netaddr()

This function derives the at_netaddr information from the n2p_paddr() table as
the MIB to provide that information isn't supported on FWSM.

=item $fwsm->at_ifaddr()

This function derives the at_ifaddr information from the n2p_paddr() table as
the MIB to provide that information isn't supported on FWSM.

=back

=head2 Table Methods imported from SNMP::Info::CiscoStats

See documentation in L<SNMP::Info::CiscoStats/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"TABLE METHODS"> for details.

=cut
