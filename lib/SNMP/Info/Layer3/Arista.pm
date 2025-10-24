# SNMP::Info::Layer3::Arista - Arista网络设备SNMP接口模块
#
# 本模块提供对Arista EOS设备的SNMP信息获取功能
# 支持数据中心交换机和路由器的网络管理
#
# Copyright (c) 2008 Arista Networks, Inc.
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
#     * Neither the name of Arista Networks, Inc. nor the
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

package SNMP::Info::Layer3::Arista;

use strict;
use warnings;
use Exporter;

# 导入Arista相关的功能模块
use SNMP::Info::Layer3;                           # 基础三层功能
use SNMP::Info::MAU;                              # MAU（介质连接单元）功能
use SNMP::Info::Aggregate 'agg_ports_ifstack';    # 聚合端口功能

@SNMP::Info::Layer3::Arista::ISA = qw/
    SNMP::Info::Aggregate
    SNMP::Info::MAU
    SNMP::Info::Layer3
    Exporter
    /;
@SNMP::Info::Layer3::Arista::EXPORT_OK = qw//;

our ( $VERSION, %GLOBALS, %MIBS, %FUNCS, %MUNGE );

$VERSION = '3.974000';

%MIBS = (
    %SNMP::Info::Layer3::MIBS,    %SNMP::Info::MAU::MIBS,
    %SNMP::Info::Aggregate::MIBS, 'ARISTA-PRODUCTS-MIB' => 'aristaDCS7124S',
);

%GLOBALS = ( %SNMP::Info::Layer3::GLOBALS, %SNMP::Info::MAU::GLOBALS, );

%FUNCS = ( %SNMP::Info::Layer3::FUNCS, %SNMP::Info::MAU::FUNCS, );

%MUNGE = ( %SNMP::Info::Layer3::MUNGE, %SNMP::Info::MAU::MUNGE, );

# use MAU-MIB for admin. duplex and admin. speed
*SNMP::Info::Layer3::Arista::i_duplex_admin
    = \&SNMP::Info::MAU::mau_i_duplex_admin;
*SNMP::Info::Layer3::Arista::i_speed_admin
    = \&SNMP::Info::MAU::mau_i_speed_admin;

# 返回厂商名称
sub vendor {
    return 'arista';
}

# 返回操作系统名称
sub os {
    return 'EOS';
}

# 获取Arista设备的EOS操作系统版本
# 从系统描述信息中解析EOS版本号
sub os_ver {
    my $arista = shift;

    # 获取系统描述信息
    # sysDescr通常包含设备型号和软件版本信息
    my $descr = $arista->description();

    # 如果描述信息存在，尝试解析版本号
    if ( defined($descr) ) {
        my $os_ver = undef;

        # 使用正则表达式匹配EOS版本格式
        # 匹配模式：\s+EOS\s+version\s+(\S+)\s+
        # 例如：Arista DCS-7124S EOS version 4.14.2F
        $os_ver = $1 if ( $descr =~ /\s+EOS\s+version\s+(\S+)\s+/ );
        return $os_ver;
    }

    # 如果无法获取描述信息，返回undef
    return;
}

# 获取Arista设备的型号信息
# 从sysObjectID翻译获取设备型号，并清理前缀
sub model {
    my $arista = shift;

    # 获取系统对象ID
    # sysObjectID唯一标识设备类型
    my $id = $arista->id();

    # 使用SNMP对象ID翻译功能获取型号名称
    # 将数字OID转换为可读的型号名称
    my $model = &SNMP::translateObj($id);

    # 如果翻译失败，返回原始ID
    return $id unless defined $model;

    # 移除Arista产品名称前缀
    # 例如：aristaDCS7124S -> DCS7124S
    $model =~ s/^arista//;
    return $model;
}

# 获取LLDP接口映射信息
# LLDP MIB没有明确定义索引的含义，在EOS上它对应dot1d端口
# 将LLDP邻居信息映射到本地接口索引
sub lldp_if {
    my $arista  = shift;
    my $partial = shift;

    # 选择其他模块可能需要的列，以便利用缓存
    # 这样可以减少总的SNMP事务数量
    # lldp_rem_desc: LLDP远程设备描述信息
    my $desc = $arista->lldp_rem_desc($partial) || {};

    # bp_index: 网桥端口索引映射表
    # 将dot1d端口号映射到ifIndex
    my $bp_index = $arista->bp_index() || {};

    my $lldp_if = {};

    # 遍历所有LLDP邻居条目
    foreach my $key ( keys %$desc ) {

        # 解析OID获取端口信息
        # OID格式通常是：时间过滤器.端口号.其他信息
        my @aOID = split( '\.', $key );
        my $port = $aOID[1];              # 第二个元素是端口号

        # 将dot1d端口号映射到ifIndex
        # 返回LLDP邻居到本地接口的映射关系
        $lldp_if->{$key} = $bp_index->{$port};
    }

    # 返回LLDP接口映射表
    # 键：LLDP邻居索引，值：对应的本地接口索引
    return $lldp_if;
}

sub set_i_vlan {
    my ( $arista, $vlan, $iid ) = @_;
    return $arista->set_qb_i_vlan( $vlan, $iid );
}

sub agg_ports { return agg_ports_ifstack(@_) }

1;
__END__

=head1 NAME

SNMP::Info::Layer3::Arista - SNMP Interface to Arista Networks EOS

=head1 AUTHOR

Bill Fenner

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $arista = new SNMP::Info(
                        AutoSpecify => 1,
                        Debug       => 1,
                        # These arguments are passed directly to SNMP::Session
                        DestHost    => 'myswitch',
                        Community   => 'public',
                        Version     => 2
		 	)
    or die "Can't connect to DestHost.\n";

 my $class      = $arista->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

Subclass for Arista Networks EOS-based devices

=head2 Inherited Classes

=over

=item SNMP::Info::Aggregate

=item SNMP::Info::Layer3

=item SNMP::Info::MAU

=back

=head2 Required MIBs

=over

=item F<ARISTA-PRODUCTS-MIB>

=item Inherited Classes' MIBs

See L<SNMP::Info::Layer3/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::Aggregate/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::MAU/"Required MIBs"> for its own MIB requirements.

=back

=head1 GLOBALS

These are methods that return scalar values from SNMP

=over

=item $arista->vendor()

Returns 'arista'

=item $arista->model()

Tries to reference $arista->id() to one of the product MIBs listed above

Removes 'arista' from the name for readability.

=item $arista->os()

Returns 'EOS'

=item $arista->os_ver()

Grabs the os version from C<sysDescr>

=back

=head2 Global Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"GLOBALS"> for details.

=head2 Global Methods imported from SNMP::Info::MAU

See documentation in L<SNMP::Info::MAU/"GLOBALS"> for details.

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=over

=item $arista->i_duplex_admin()

Returns info from F<MAU-MIB>

=item $arista->i_speed_admin()

Returns info from F<MAU-MIB>

=item $arista->lldp_if()

Returns the mapping to the SNMP Interface Table.

=item C<agg_ports>

Returns a HASH reference mapping from slave to master port for each member of
a port bundle on the device. Keys are ifIndex of the slave ports, Values are
ifIndex of the corresponding master ports.

=back

=head2 Table Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::MAU

See documentation in L<SNMP::Info::MAU/"TABLE METHODS"> for details.

=head1 SET METHODS

These are methods that provide SNMP set functionality for overridden methods
or provide a simpler interface to complex set operations.  See
L<SNMP::Info/"SETTING DATA VIA SNMP"> for general information on set
operations.

=over

=item set_i_vlan()

=back

=cut
