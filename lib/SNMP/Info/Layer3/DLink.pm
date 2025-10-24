# SNMP::Info::Layer3::DLink - D-Link网络设备SNMP接口模块
# 本模块提供对D-Link网络设备的SNMP信息获取功能
# 支持D-Link交换机和路由器的网络管理

# 版权信息
# Copyright (c) 2019 by The Netdisco Developer Team.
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

package SNMP::Info::Layer3::DLink;

use strict;
use warnings;
use Exporter;

# 导入D-Link相关的功能模块
use SNMP::Info::Layer3;    # 基础三层功能

# 定义继承关系，继承基础三层功能
@SNMP::Info::Layer3::DLink::ISA       = qw/SNMP::Info::Layer3 Exporter/;
@SNMP::Info::Layer3::DLink::EXPORT_OK = qw//;

our ( $VERSION, %GLOBALS, %FUNCS, %MIBS, %MUNGE );

$VERSION = '3.974000';

# 定义所需的MIB信息，合并基础三层MIB和D-Link专用MIB
%MIBS = (
    %SNMP::Info::Layer3::MIBS,
    'DLINK-ID-REC-MIB'        => 'dlink',                     # D-Link ID记录MIB
    'SWPRIMGMT-DES3200-MIB'   => 'dlink-des3200SeriesProd',   # DES3200系列产品MIB
    'SWPRIMGMT-DES30XXP-MIB'  => 'dlink-des30xxproductProd',  # DES30XXP产品MIB
    'SWPRIMGMT-DES1228ME-MIB' =>
        'dlink-des1228MEproductProd',                         # DES1228ME产品MIB
    'SWDES3528-52PRIMGMT-MIB' => 'dlink-Des3500Series',  # DES3500系列MIB
    'DES-1210-28-AX'          => 'des-1210-28ax',        # DES-1210-28-AX MIB
    'DES-1210-10MEbx'         => 'des-1210-10mebx',      # DES-1210-10MEbx MIB
    'DES-1210-26MEbx'         => 'des-1210-26mebx',      # DES-1210-26MEbx MIB
    'DES-1210-52-BX'          => 'des-1210-52bx',        # DES-1210-52-BX MIB
    'DES-1210-52-CX'          => 'des-1210-52-cx',       # DES-1210-52-CX MIB
    'DGS-1210-24-AX'          => 'dgs-1210-24ax',        # DGS-1210-24-AX MIB
);

# 定义全局变量，合并基础三层全局变量
%GLOBALS = ( %SNMP::Info::Layer3::GLOBALS, );

# 定义函数映射，合并基础三层函数和D-Link专用函数
%FUNCS = (
    %SNMP::Info::Layer3::FUNCS,
    'dlink_fw' => 'probeSoftwareRev',                    # D-Link固件版本
    'dlink_hw' => 'probeHardwareRev',                    # D-Link硬件版本

    # 由于这些MIB不再在netdisco-mibs集合中，已替换为OID
    # netdisco-mibs中MIB移除的提交引用：
    # d6ec3f15861e28d220a681e7fa3b222c21664fda
    'dlink_stp_i_root_port' =>
        '.1.3.6.1.4.1.171.12.15.2.3.1.18',    # D-Link STP根端口
    'dlink_serial_no' => '.1.3.6.1.4.1.171.12.1.1.12',    # D-Link序列号

    # TODO: 下面方法调用中使用的硬编码OID应该
    # replaced similarly and use the library getter methods
);

%MUNGE = ( %SNMP::Info::Layer3::MUNGE, );

# 获取D-Link设备的网络层信息
# 修改基础三层网络层信息，启用二层和三层功能
sub layers {
    my $dlink = shift;

    # 获取基础三层网络层信息
    my $layers = $dlink->SUPER::layers();
    if ($layers) {

        # 启用二层功能（位置5）
        substr $layers, 5, 1, "1";

        # 启用三层功能（位置6）
        substr $layers, 6, 1, "1";
    }

    # 返回修改后的网络层信息
    return $layers;
}

# 获取D-Link设备的型号信息
# 从系统对象ID中提取型号名称
sub model {
    my $dlink = shift;

    # 获取系统对象ID
    my $id = $dlink->id();

    # 使用SNMP对象ID翻译功能获取型号名称
    my $model = &SNMP::translateObj($id);

    # 如果翻译失败，返回原始ID
    return $id unless defined $model;

    # 如果型号名称不是dlink-products，返回型号名称
    if ( defined $model && $model !~ /dlink-products/ ) {
        return $model;
    }
    else {
        # 如果没有设备MIB，使用系统描述
        return $dlink->description();
    }
}

# ifDescr is the same for all interfaces in a class, but the ifName is
# unique, so let's use that for port name.
sub interfaces {
    my $dlink   = shift;
    my $partial = shift;

    my $interfaces = $dlink->orig_i_name($partial);
    return $interfaces;
}

sub vendor {
    return 'dlink';
}

sub serial {
    my $dlink = shift;
    my $model = $dlink->model();
    my $id    = $dlink->id();
    my $serial;
    if ( $model =~ /1210/ ) {

        #Due to the zoo of MIB from DLink by 1210 series
        $serial->{0} = $dlink->session()->get( $id . '.1.30.0' );
    }
    else {
        $serial = $dlink->dlink_serial_no();
    }

    return $serial->{0}
        if ( defined $serial->{0}
        and $serial->{0} !~ /^\s*$/
        and $serial->{0} !~ 'NOSUCHOBJECT' );
    return $dlink->SUPER::serial();
}

sub fwver {
    my $dlink = shift;
    my $model = $dlink->model();
    my $id    = $dlink->id();
    my $fw;
    if ( $model =~ /1210/ ) {

        #Due to the zoo of MIB from DLink by 1210 series
        $fw->{0} = $dlink->session()->get( $id . '.1.3.0' );
    }
    else {
        $fw = $dlink->dlink_fw();
    }
    return $fw->{0}
        if ( defined $fw->{0}
        and $fw->{0} !~ /^\s*$/
        and $fw->{0} !~ 'NOSUCHOBJECT' );
}

sub hwver {
    my $dlink = shift;
    my $model = $dlink->model();
    my $id    = $dlink->id();
    my $hw;
    if ( $model =~ /1210/ ) {

        #Due to the zoo of MIB from DLink by 1210 series
        $hw->{0} = $dlink->session()->get( $id . '.1.2.0' );
    }
    else {
        $hw = $dlink->dlink_hw();
    }
    return $hw->{0}
        if ( defined $hw->{0}
        and $hw->{0} !~ /^\s*$/
        and $hw->{0} !~ 'NOSUCHOBJECT' );
}

sub stp_i_root_port {
    my $dlink = shift;
    my $model = $dlink->model();
    my $id    = $dlink->id();
    my $stp_i_root_port;
    if ( $model =~ /1210-(?:10|26)/ ) {

        #Due to the zoo of MIB from DLink by 1210 series
        $stp_i_root_port->{0} = $dlink->session()->get( $id . '.6.1.13.0' );
    }
    else {
        $stp_i_root_port = $dlink->dlink_stp_i_root_port();
    }
    return $stp_i_root_port
        if ( defined $stp_i_root_port->{0}
        and $stp_i_root_port->{0} !~ /^\s*$/
        and $stp_i_root_port->{0} !~ 'NOSUCHOBJECT' );
    return $dlink->SUPER::stp_i_root_port();
}

1;
__END__

=head1 NAME

SNMP::Info::Layer3::DLink - SNMP Interface to DLink Devices

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $dlink = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myrouter',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class      = $dlink->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

Subclass for DLink devices.

=head2 Inherited Classes

=over

=item SNMP::Info::Layer3

=back

=head2 Required MIBs

=over

=item F<DLINK-ID-REC-MIB>

=item F<SWPRIMGMT-DES3200-MIB>

=item F<SWPRIMGMT-DES30XXP-MIB>

=item F<SWPRIMGMT-DES1228ME-MIB>

=item F<SWDES3528-52PRIMGMT-MIB>

=item F<DES-1210-28-AX>

=item F<DES-1210-10MEbx>

=item F<DES-1210-26MEbx>

=item F<DES-1210-52-BX>

=item F<DES-1210-52-CX>

=item F<DGS-1210-24-AX>

=back

=head2 Inherited Classes' MIBs

See L<SNMP::Info::Layer3/"Required MIBs"> for its own MIB requirements.

=head1 GLOBALS

These are methods that return scalar value from SNMP

=over

=item $dlink->layers()

Makes sure to always report layer 2 and 3.

=item $dlink->model()

Returns the ID or else description.

=item $dlink->vendor()

Returns 'dlink'.

=item $dlink->serial()

Returns serial number.

=item $dlink->fwver()

Returns the firmware version.

=item $dlink->hwver()

Returns the hardware version.

=item $dlink->stp_i_root_port()

Returns the STP root port.

=back

=head2 Globals imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"GLOBALS"> for details.

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=over

=item $dlink->interfaces();

Returns the map between SNMP Interface Identifier (iid) and C<ifName>.

=back

=head2 Table Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"TABLE METHODS"> for details.

=cut
