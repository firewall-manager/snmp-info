package SNMP::Info::Layer3::SonicWALL;

# Copyright (c) 2011 Netdisco Project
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

use strict;
use warnings;
use Exporter;
use SNMP::Info::Layer3;

@SNMP::Info::Layer3::SonicWALL::ISA       = qw/SNMP::Info::Layer3 Exporter/;
@SNMP::Info::Layer3::SonicWALL::EXPORT_OK = qw//;

our ( $VERSION, %GLOBALS, %MIBS, %FUNCS, %MUNGE );

$VERSION = '3.974000';

%MIBS
    = ( %SNMP::Info::Layer3::MIBS, 'SNWL-COMMON-MIB' => 'snwlCommonModule', );

%GLOBALS = (
    %SNMP::Info::Layer3::GLOBALS,

    #From SNWL-COMMON-MIB
    'sw_model'    => 'snwlSysModel',
    'sw_serial'   => 'snwlSysSerialNumber',
    'sw_firmware' => 'snwlSysFirmwareVersion',
);

%FUNCS = ( %SNMP::Info::Layer3::FUNCS, );

%MUNGE = ( %SNMP::Info::Layer3::MUNGE, );

# 获取SonicWALL设备的厂商信息
# 返回固定的SonicWALL厂商标识
sub vendor {
    return 'sonicwall';
}

# 获取SonicWALL设备的操作系统信息
# 从固件版本中识别操作系统类型（增强版或标准版）
sub os {
    my $sonicos = shift;

    # 获取固件版本信息
    # sw_firmware: SonicWALL固件版本
    my $swos = $sonicos->sw_firmware();

    # 检查是否为增强版操作系统
    # Enhanced版本提供更多功能
    if ( $swos =~ /Enhanced/ ) {
        return 'sonicos enhanced';
    }

    # 默认为标准版操作系统
    return 'sonicos standard';
}

# 获取SonicWALL设备的操作系统版本
# 从固件版本字符串中提取版本号
sub os_ver {
    my $sonicosver = shift;

    # 获取固件版本信息
    my $osver = $sonicosver->sw_firmware();

    # 从固件版本字符串中提取版本号
    # 格式通常为："产品名称 版本类型 版本号"
    # 例如："SonicOS Enhanced 6.5.4.0" -> "6.5.4.0"
    if ( $osver =~ /\S+\s\S+\s(\S+)/ ) {
        return $1;
    }
}

# 获取SonicWALL设备的序列号
# 从SonicWALL专用MIB中获取设备序列号
sub serial {
    my $sw = shift;

    # 获取SonicWALL序列号
    # sw_serial: SonicWALL系统序列号
    my $serial = $sw->sw_serial();

    # 返回序列号
    return $serial;
}

# 获取SonicWALL设备的型号信息
# 从SonicWALL专用MIB中获取设备型号
sub model {
    my $swmodel = shift;

    # 获取SonicWALL型号
    # sw_model: SonicWALL系统型号
    my $model = $swmodel->sw_model();

    # 返回型号信息
    return $model;
}

1;
__END__

=head1 NAME

SNMP::Info::Layer3::SonicWALL - SNMP Interface to L3 SonicWALL Firewall

=head1 AUTHOR

phishphreek@gmail.com

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $router = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myrouter',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class      = $router->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

Subclass for SonicWALL Firewalls

=head2 Inherited Classes

=over

=item SNMP::Info::Layer3

=back

=head2 Required MIBs

=over

=item F<SONICWALL-SMI>

=item F<SNWL-COMMON-MIB>

=item Inherited Classes' MIBs

See L<SNMP::Info::Layer3/"Required MIBs"> for its own MIB requirements.

=back

=head1 GLOBALS

These are methods that return scalar value from SNMP

=head2 Overrides

=over

=item $router->vendor()

Returns C<'sonicwall'>

=item $router->os()

Returns C<'sonicos enhanced'> or C<'sonicos standard'> based on C<'snwlSysFirmwareVersion'>

=item $router->os_ver()

Returns C<'snwlSysFirmwareVersion'>

=item $router->model()

Returns C<'snwlSysModel'>

=item $router->serial()

Returns the MAC address of the first X0/LAN interface.

=back

=head2 Globals imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"GLOBALS"> for details.

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=head2 Table Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"TABLE METHODS"> for details.

=cut

