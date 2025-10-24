# SNMP::Info::Layer3::H3C - H3C网络设备SNMP接口模块
#
# 本模块提供对H3C网络设备的SNMP信息获取功能
# 支持H3C交换机和路由器的网络管理
#
# Copyright (c) 2018 Jeroen van Ingen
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

package SNMP::Info::Layer3::H3C;

use strict;
use warnings;
use Exporter;

# 导入基础三层功能模块
use SNMP::Info::Layer3;

# 导入IEEE 802.3ad链路聚合功能模块
use SNMP::Info::IEEE802dot3ad 'agg_ports_lag';

# 定义继承关系，继承IEEE 802.3ad、基础三层功能和导出器
@SNMP::Info::Layer3::H3C::ISA = qw/
    SNMP::Info::IEEE802dot3ad
    SNMP::Info::Layer3
    Exporter
    /;

# 定义导出函数
@SNMP::Info::Layer3::H3C::EXPORT_OK = qw/
    agg_ports
    /;

our ( $VERSION, %GLOBALS, %MIBS, %FUNCS, %MUNGE );

$VERSION = '3.974000';

# 定义所需的MIB信息，合并基础三层、IEEE 802.3ad和H3C专用MIB
%MIBS = (
    %SNMP::Info::Layer3::MIBS,           # 基础三层MIB
    %SNMP::Info::IEEE802dot3ad::MIBS,    # IEEE 802.3ad链路聚合MIB
    'HH3C-LswDEVM-MIB'               => 'hh3cDevMFanStatus',    # H3C设备管理MIB
    'HH3C-LswINF-MIB'                => 'hh3cSlotPortMax',      # H3C接口信息MIB
    'HH3C-LSW-DEV-ADM-MIB'           => 'hh3cLswSysVersion',    # H3C设备管理MIB
    'HH3C-PRODUCT-ID-MIB'            => 'hh3c-s5500-28C-EI',    # H3C产品ID MIB
    'HH3C-ENTITY-VENDORTYPE-OID-MIB' => 'hh3cevtOther',         # H3C实体厂商类型MIB
);

# 定义全局变量映射，合并基础三层全局变量和H3C专用变量
%GLOBALS = (
    %SNMP::Info::Layer3::GLOBALS,                               # 基础三层全局变量
    'fan'        => 'hh3cDevMFanStatus.1',                      # 风扇状态
    'ps1_status' => 'hh3cDevMPowerStatus.1',                    # 电源1状态
    'ps2_status' => 'hh3cDevMPowerStatus.2',                    # 电源2状态
);

# 定义函数映射，合并基础三层、IEEE 802.3ad和H3C专用函数
%FUNCS = (
    %SNMP::Info::Layer3::FUNCS,                  # 基础三层函数
    %SNMP::Info::IEEE802dot3ad::FUNCS,           # IEEE 802.3ad函数
    i_duplex_admin => 'hh3cifEthernetDuplex',    # H3C以太网双工管理
);

# 定义数据转换函数映射，合并基础三层和IEEE 802.3ad转换函数
%MUNGE = (
    %SNMP::Info::Layer3::MUNGE,                  # 基础三层数据转换
    %SNMP::Info::IEEE802dot3ad::MUNGE,           # IEEE 802.3ad数据转换
);

# 获取H3C设备的厂商信息
# 从实体MIB中获取制造商名称，默认为h3c
sub vendor {
    my $h3c = shift;

    # 获取实体物理制造商名称
    # entPhysicalMfgName(1): 获取第一个实体的制造商名称
    my $mfg = $h3c->entPhysicalMfgName(1) || {};

    # 返回制造商名称，如果获取失败则默认为"h3c"
    return $mfg->{1} || "h3c";
}

# 获取H3C设备的型号信息
# 从多个来源尝试获取设备型号，包括描述信息、实体信息和系统ID
sub model {
    my $h3c = shift;

    # 获取系统对象ID
    my $id = $h3c->id() || '';

    # 获取系统描述信息
    my $descr = $h3c->description() || '';

    # 获取实体物理类别信息
    # entPhysicalClass(2): 获取第二个实体的类别
    my $entclass = $h3c->entPhysicalClass(2) || {};
    my $entity   = $entclass->{2}            || '';

    # 获取实体物理名称信息
    # entPhysicalName(2): 获取第二个实体的名称
    my $entname = $h3c->entPhysicalName(2) || {};

    # 优先从系统描述中提取型号信息
    # 描述格式通常为多行，第二行包含型号信息
    if ( $descr =~ /^.*\n(.*)\n/ ) {
        return $1;
    }

    # 如果实体类别是机箱（3或chassis），使用实体名称
    elsif ( $entity =~ /^(3|chassis)$/ ) {
        return $entname->{2};
    }

    # 最后尝试使用SNMP对象ID翻译
    else {
        return &SNMP::translateObj($id) || $id;
    }
}

# 获取H3C设备的操作系统信息
# 从系统描述中提取操作系统名称
sub os {
    my $h3c = shift;

    # 获取系统描述信息
    my $descr = $h3c->description();

    # 尝试从描述中提取操作系统名称
    # 描述格式通常为："操作系统名称 Platform Software"
    return $1 if ( $descr =~ /(\S+)\s+Platform Software/ );

    # 如果无法提取，返回默认的H3C
    return "H3C";
}

# 获取H3C设备的操作系统版本
# 从系统描述或实体MIB中提取软件版本信息
sub os_ver {
    my $h3c   = shift;
    my $descr = $h3c->description();

# 不使用hh3cLswSysVersion()，因为它只显示基础版本，没有发布详情
# my $version = $h3c->hh3cLswSysVersion(); # Don't use, indicates base version only, no release details

    # 获取实体物理软件版本信息
    # entPhysicalSoftwareRev(2): 获取第二个实体的软件版本
    my $ver_release = $h3c->entPhysicalSoftwareRev(2) || {};
    my $os_ver      = undef;

    # 尝试从系统描述中提取软件版本信息
    # 格式1: "Software Version 版本号, Release 发布号"
    $os_ver = "$1 $2"
        if ( $descr =~ /Software Version ([^,]+),.*(Release\s\S+)/i );

    # 格式2: "Product Version 版本号"
    $os_ver = "$1" if ( $descr =~ /Product Version ([0-9.]+)/i );

    # 优先返回实体软件版本，其次返回从描述中提取的版本
    return $ver_release->{2} || $os_ver;
}

# 获取需要忽略的接口列表
# 忽略回环接口（lo0等）
sub i_ignore {
    my $l3      = shift;
    my $partial = shift;

    # 获取接口信息
    my $interfaces = $l3->interfaces($partial) || {};

    my %i_ignore;

    # 遍历所有接口，查找需要忽略的接口
    foreach my $if ( keys %$interfaces ) {

        # 忽略回环接口（lo0、lo1等）
        if ( $interfaces->{$if} =~ /\blo\d*\b/i ) {
            $i_ignore{$if}++;
        }
    }

    # 返回需要忽略的接口哈希表
    # 键：接口索引，值：忽略标志
    return \%i_ignore;
}

# 获取聚合端口信息
# 返回链路聚合端口的映射关系
sub agg_ports { return agg_ports_lag(@_) }

# 重写并始终返回空的FDB索引映射
# 参见：https://github.com/netdisco/snmp-info/issues/218
# 如果没有FDB->VLAN映射可用，FDB被假定为VLAN，这对H3C是可以的
# 否则H3C将提供损坏的VLAN映射，节点将在所有VLAN之间跳跃
sub qb_fdb_index {
    return {};
}

1;
__END__

=head1 NAME

SNMP::Info::Layer3::H3C - SNMP Interface to L3 Devices, H3C & HP A-series

=head1 AUTHORS

Jeroen van Ingen

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $h3c = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myrouter',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class      = $h3c->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

Subclass for H3C & HP A-series devices

=head2 Inherited Classes

=over

=item SNMP::Info::Layer3

=item SNMP::Info::IEEE802dot3ad

=back

=head2 Required MIBs

=over

=item F<HH3C-LswDEVM-MIB>

=item F<HH3C-LswINF-MIB>

=item F<HH3C-LSW-DEV-ADM-MIB>

=item F<HH3C-PRODUCT-ID-MIB>

=item F<HH3C-ENTITY-VENDORTYPE-OID-MIB>

=item Inherited Classes' MIBs

See L<SNMP::Info::IEEE802dot3ad> for its own MIB requirements.

See L<SNMP::Info::Layer3> for its own MIB requirements.

=back

=head1 GLOBALS

These are methods that return scalar value from SNMP

=over

=item $h3c->model()

Returns the model from C<sysObjectID> or C<entPhysicalClass>.

=item $h3c->vendor()

Returns value for C<entPhysicalMfgName.1>.

=item $h3c->os()

Returns the OS extracted from C<sysDescr>.

=item $h3c->os_ver()

Returns the software version. Either C<entPhysicalSoftwareRev.2> or extracted from
C<sysDescr>.

=item $h3c->qb_fdb_index()

overwritten to always return empty hash as implementation on 
h3c is broken.

=back

=head2 Globals imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3> for details.

=head2 Globals imported from SNMP::Info::IEEE802dot3ad

See documentation in L<SNMP::Info::IEEE802dot3ad> for details.

=head1 TABLE ENTRIES

These are methods that return tables of information in the form of a reference
to a hash.

=head2 Overrides

=over

=item $h3c->i_ignore()

Returns reference to hash.  Increments value of IID if port is to be ignored.

Ignores loopback

=item C<agg_ports>

Returns a HASH reference mapping from slave to master port for each member of
a port bundle on the device. Keys are ifIndex of the slave ports, Values are
ifIndex of the corresponding master ports.

=back

=head2 Table Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3> for details.

=head2 Table Methods imported from SNMP::Info::IEEE802dot3ad

See documentation in L<SNMP::Info::IEEE802dot3ad> for details.

=cut
