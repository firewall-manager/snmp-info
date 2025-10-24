# SNMP::Info::Layer3::CiscoASA - Cisco ASA防火墙设备SNMP接口模块
#
# 本模块提供对Cisco ASA（自适应安全设备）的SNMP信息获取功能
# 支持防火墙、VPN和网络安全设备的网络管理
#
# Copyright (c) 2013 Moe Kraus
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
# LIABLE FOR
# ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
# CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
# SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
# INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
# CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
# ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
# POSSIBILITY OF SUCH DAMAGE.

package SNMP::Info::Layer3::CiscoASA;

use strict;
use warnings;
use Exporter;

# 导入Cisco ASA相关的功能模块
use SNMP::Info::CiscoStats;    # Cisco统计信息
use SNMP::Info::Layer3;        # 基础三层功能

# 定义继承关系
@SNMP::Info::Layer3::CiscoASA::ISA = qw/
    SNMP::Info::CiscoStats
    SNMP::Info::Layer3
    Exporter/;
@SNMP::Info::Layer3::CiscoASA::EXPORT_OK = qw//;

our ( $VERSION, %GLOBALS, %MIBS, %FUNCS, %MUNGE );

$VERSION = '3.974000';

# 定义所需的MIB信息，合并继承模块的MIB
%MIBS = ( %SNMP::Info::Layer3::MIBS, %SNMP::Info::CiscoStats::MIBS, );

# 定义全局变量映射，合并继承模块的全局变量
%GLOBALS
    = ( %SNMP::Info::Layer3::GLOBALS, %SNMP::Info::CiscoStats::GLOBALS, );

# 定义函数映射，合并继承模块的函数
%FUNCS = (
    %SNMP::Info::Layer3::FUNCS,
    %SNMP::Info::CiscoStats::FUNCS,
    'mac_table' => 'ifPhysAddress',    # 物理地址表
);

# 定义数据转换函数映射，合并继承模块的转换函数
%MUNGE = (
    %SNMP::Info::Layer3::MUNGE,
    %SNMP::Info::CiscoStats::MUNGE,
    'mac_table' => \&SNMP::Info::munge_mac,    # MAC地址转换函数
);

# 获取基础MAC地址
# 从ASA设备的MAC地址表中获取有效的基础MAC地址
sub b_mac {
    my ($asa) = shift;

    # 获取MAC地址表
    # mac_table()返回设备上所有接口的物理地址
    my $macs = $asa->mac_table();
    my @macs;

    # 遍历所有MAC地址，收集有效的地址
    foreach my $i ( keys %$macs ) {
        my $mac = $macs->{$i};

        # 过滤掉无效的MAC地址
        # 正则表达式匹配模式：(0{1,2}:){2}(00|01)
        # 这个模式匹配以00:00:或00:01:开头的MAC地址
        # 这些通常是无效的或占位符地址
        if ( $mac !~ m/(0{1,2}:){2}(00|01)/ ) {
            push( @macs, $mac );
        }

        # 对MAC地址列表进行排序
        # 这样可以确保返回的地址是可预测的
        @macs = sort(@macs);
    }

    # 返回排序后列表中的第一个（最小的）MAC地址
    # 这通常代表设备的基础MAC地址
    return $macs[0];
}

# 获取接口描述信息
# 重写基础接口描述函数，返回配置的接口名称而不是"Adaptive Security Appliance '配置接口名称' interface"
# Cisco ASA设备的接口描述格式通常为：'接口名称'，需要提取引号内的实际名称
sub i_description {
    my $self    = shift;
    my $partial = shift;

    # 获取原始接口描述信息
    # orig_i_description()返回从SNMP获取的原始描述
    my $i_descr = $self->orig_i_description($partial) || {};

    # 处理每个接口的描述信息
    # Cisco ASA的接口描述格式：'GigabitEthernet0/0' 或 'Management0/0'
    foreach my $ifindex ( keys %$i_descr ) {

        # 使用正则表达式提取单引号内的内容
        # 匹配模式：'(.*)' - 捕获单引号之间的所有内容
        $i_descr->{$ifindex} =~ /'(.*)'/;

        # 如果成功匹配到引号内的内容，则使用提取的内容
        # 否则保持原始描述不变
        $i_descr->{$ifindex} = $1
            if defined $1;
    }

    # 返回处理后的接口描述哈希表
    # 键：接口索引，值：清理后的接口名称
    return $i_descr;
}

# 解析网络地址
# 重写基础IPv6方法，因为Cisco ASA不符合RFC4001 4.1标准，缺少八位字节数量
# 而是像CISCO-IETF-IP-MIB一样进行索引
# 处理Cisco ASA设备上的网络地址格式，支持IPv4和IPv6地址解析
sub parse_inetaddress {
    my ( $info, $inetaddress ) = @_;

    # 将地址字符串按点号分割成数组
    # 地址格式：类型.八位字节1.八位字节2.八位字节3.八位字节4...
    my @parts = split( /\./, $inetaddress );

    # 第一部分是InetAddressType（地址类型标识符）
    # 1=IPv4, 2=IPv6, 3=IPv4z, 4=IPv6z
    my $addrtype = shift @parts;

    # 第二部分应该是八位字节数量，但在Cisco ASA上缺失
    # 直接处理地址数据部分

    # 处理IPv4地址（类型1）
    if ( $addrtype == 1 ) {

        # 取前4个八位字节组成IPv4地址
        my @ipv4 = @parts[ 0 .. 3 ];
        return {
            type    => $addrtype,
            address => join( '.', @ipv4 ),    # 用点号连接成标准IPv4格式
        };
    }

    # 处理IPv6地址（类型2）
    if ( $addrtype == 2 ) {

        # 取前16个八位字节组成IPv6地址
        my @ipv6 = @parts[ 0 .. 15 ];

        # 将字节数组转换为十六进制字符串，用冒号分隔
        return {
            type    => $addrtype,
            address => join( ':', unpack( '(H4)*', pack( 'C*', @ipv6 ) ) ),
        };
    }

    # 处理带区域标识的IPv4地址（类型3）
    elsif ( $addrtype == 3 ) {

        # 与普通IPv4处理方式相同
        my @ipv4 = @parts[ 0 .. 3 ];
        return {
            type    => $addrtype,
            address => join( '.', @ipv4 ),
        };
    }

    # 处理带区域标识的IPv6地址（类型4）
    elsif ( $addrtype == 4 ) {

        # 与普通IPv6处理方式相同
        my @ipv6 = @parts[ 0 .. 15 ];
        return {
            type    => $addrtype,
            address => join( ':', unpack( '(H4)*', pack( 'C*', @ipv6 ) ) ),
        };
    }

    # 如果遇到不支持地址类型，在调试模式下输出警告
    elsif ( $info->debug() ) {
        print("unsupported address type '$addrtype'\n");
    }

    # 返回undef表示解析失败
    return;
}

1;
__END__

=head1 NAME

SNMP::Info::Layer3::CiscoASA - Cisco Adaptive Security Appliance

=head1 AUTHOR

Moe Kraus

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $asa = new SNMP::Info(
                        AutoSpecify => 1,
                        Debug       => 1,
                        # These arguments are passed directly to SNMP::Session
                        DestHost    => 'myswitch',
                        Community   => 'public',
                        Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class      = $asa->class();
 print "SNMP::Info determined this device to fall under subclass: $class\n";

=head1 DESCRIPTION

Subclass for Cisco ASA Devices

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

These are methods that return scalar value from SNMP

=over

=item $asa->b_mac()

Returns base mac.
Overrides base mac function in L<SNMP::Info::Layer3>.

=item $asa->i_description()

Overrides base interface description function in L<SNMP::Info> to return the
configured interface name instead of "Adaptive Security Appliance
'$configured interface name' interface".

=item $asa->parse_inetaddress()

Overrides base IPv6 method L<SNMP::Info::IPv6/parse_inetaddress> because Cisco ASA
doesn't conform to RFC4001 4.1 because it is missing the number of octets.
Instead it is indexed like the CISCO-IETF-IP-MIB.

=back

=head2 Globals imported from SNMP::Info::CiscoStats

See documentation in L<SNMP::Info::CiscoStats/"GLOBALS"> for details.

=head2 Global Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"GLOBALS"> for details.

=head1 TABLE METHODS

These are methods that return tables of information in the form of a
reference to a hash.

=head2 Table Methods imported from SNMP::Info::CiscoStats

See documentation in L<SNMP::Info::CiscoStats/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"TABLE METHODS"> for details.

=cut
