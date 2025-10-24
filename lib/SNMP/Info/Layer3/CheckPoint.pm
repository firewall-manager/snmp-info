# SNMP::Info::Layer3::CheckPoint - CheckPoint防火墙设备SNMP接口模块
# 本模块提供对CheckPoint防火墙设备的SNMP信息获取功能
# 支持CheckPoint防火墙和网络安全设备的网络管理

# 版权信息
# Copyright (c) 2008 Bill Fenner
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

package SNMP::Info::Layer3::CheckPoint;

use strict;
use warnings;
use Exporter;

# 导入CheckPoint相关的功能模块
use SNMP::Info::Layer3;    # 基础三层功能

# 定义继承关系，继承基础三层功能
@SNMP::Info::Layer3::CheckPoint::ISA       = qw/SNMP::Info::Layer3 Exporter/;
@SNMP::Info::Layer3::CheckPoint::EXPORT_OK = qw//;

our ( $VERSION, %GLOBALS, %MIBS, %FUNCS, %MUNGE );

$VERSION = '3.974000';

# 定义所需的MIB信息，合并基础三层MIB和CheckPoint专用MIB
%MIBS = (
    %SNMP::Info::Layer3::MIBS,
    'CHECKPOINT-MIB'      => 'fwProduct',             # CheckPoint防火墙MIB
    'UCD-SNMP-MIB'        => 'versionTag',            # UCD SNMP MIB
    'NET-SNMP-TC'         => 'netSnmpAliasDomain',    # Net-SNMP类型定义
    'NET-SNMP-EXTEND-MIB' => 'nsExtendNumEntries',    # Net-SNMP扩展MIB
    'HOST-RESOURCES-MIB'  => 'hrSystem',              # 主机资源MIB
);

# 定义全局变量，合并基础三层全局变量和CheckPoint专用全局变量
%GLOBALS = (
    %SNMP::Info::Layer3::GLOBALS,
    'netsnmp_vers'   => 'versionTag',                  # Net-SNMP版本
    'hrSystemUptime' => 'hrSystemUptime',              # 系统运行时间
    'serial_number'  => 'svnApplianceSerialNumber',    # 设备序列号
    'product_name'   => 'svnApplianceProductName',     # 产品名称
    'manufacturer'   => 'svnApplianceManufacturer',    # 制造商
    'version'        => 'svnVersion',                  # 软件版本
);

# 定义函数映射，合并基础三层函数和CheckPoint专用函数
%FUNCS = (
    %SNMP::Info::Layer3::FUNCS,

    # Net-SNMP扩展表，可以自定义添加CheckPoint版本信息
    'extend_output_table' => 'nsExtendOutputFull',     # 扩展输出表
);

# 定义数据转换函数，合并基础三层转换函数
%MUNGE = ( %SNMP::Info::Layer3::MUNGE, );

# 获取CheckPoint设备的厂商信息
# 从制造商字段获取或返回默认的CheckPoint标识
sub vendor {
    my $ckp = shift;

    # 如果制造商字段存在，返回小写的制造商名称
    if ( defined $ckp->manufacturer ) {
        return lc $ckp->manufacturer;
    }

    # 否则返回默认的CheckPoint标识
    else {
        return 'checkpoint';
    }
}

# 获取CheckPoint设备的型号信息
# 从多个来源尝试获取设备型号
sub model {
    my $ckp = shift;

    # 获取系统对象ID
    my $id = $ckp->id;

    # 使用SNMP对象ID翻译功能获取型号名称
    my $model = &SNMP::translateObj($id);

    # 优先使用产品名称
    if ( defined $ckp->product_name ) {
        return $ckp->product_name;
    }

    # 如果产品名称不可用，使用翻译的型号名称
    elsif ( defined $model ) {

        # 清理型号名称，移除checkPoint前缀
        $model =~ s/^checkPoint//;
        return $model;
    }

    # 最后返回原始ID
    else {
        return $id;
    }
}

sub os {
    return 'checkpoint';
}

sub os_ver {
    my $ckp = shift;
    if ( defined $ckp->version ) {
        return $ckp->version;
    }
    else {
        my $extend_table = $ckp->extend_output_table() || {};

        my $descr  = $ckp->description();
        my $vers   = $ckp->netsnmp_vers();
        my $os_ver = undef;

        foreach my $ex ( keys %$extend_table ) {
            ( my $name = pack( 'C*', split( /\./, $ex ) ) )
                =~ s/[^[:print:]]//g;
            if ( $name eq 'ckpVersion' ) {
                return $1
                    if ( $extend_table->{$ex}
                    =~ /^This is Check Point's software version (.*)$/ );
                last;
            }
        }

        $os_ver = $1 if ( $descr =~ /^\S+\s+\S+\s+(\S+)\s+/ );
        if ($vers) {
            $os_ver = "???" unless defined($os_ver);
            $os_ver .= " / Net-SNMP " . $vers;
        }
        return $os_ver;
    }
}

sub serial {
    my $ckp = shift;

    if ( defined $ckp->serial_number ) {
        return $ckp->serial_number;
    }
    else {
        my $extend_table = $ckp->extend_output_table() || {};

        foreach my $ex ( keys %$extend_table ) {
            ( my $name = pack( 'C*', split( /\./, $ex ) ) )
                =~ s/[^[:print:]]//g;
            if ( $name eq 'ckpAsset' ) {
                return $1
                    if ( $extend_table->{$ex} =~ /Serial Number: (\S+)/ );
                last;
            }
        }
    }
    return '';
}

sub layers {
    return '01001100';
}

# sysUptime gives us the time since the SNMP daemon has restarted,
# so return the system uptime since that's probably what the user
# wants.  (Caution: this could cause trouble if using
# sysUptime-based discontinuity timers or other TimeStamp
# objects.
sub uptime {
    my $ckp = shift;
    my $uptime;

    $uptime = $ckp->hrSystemUptime();
    return $uptime if defined $uptime;

    return $ckp->SUPER::uptime();
}

sub i_ignore {
    my $l3      = shift;
    my $partial = shift;

    my $interfaces = $l3->interfaces($partial) || {};

    my %i_ignore;
    foreach my $if ( keys %$interfaces ) {

        # lo0 etc
        if ( $interfaces->{$if} =~ /\blo\d*\b/i ) {
            $i_ignore{$if}++;
        }
    }
    return \%i_ignore;
}

1;
__END__

=head1 NAME

SNMP::Info::Layer3::CheckPoint - SNMP Interface to CheckPoint Devices

=head1 AUTHORS

Ambroise Rosset

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $ckp = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myrouter',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class      = $ckp->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

Subclass for CheckPoint Devices.

=head2 WARNING

To correctly and completely work on IPSO based devices, you should
add the following line in the file C</etc/snmp/snmpd.local.conf> on each
of your CheckPoint devices:

 # Netdisco SNMP configuration
 extend  ckpVersion /opt/CPsuite-R77/fw1/bin/fw ver
 extend  ckpAsset /bin/clish -c 'show asset all'

=head2 Inherited Classes

=over

=item SNMP::Info::Layer3

=back

=head2 Required MIBs

=over

=item F<CHECKPOINT-MIB>

=item F<UCD-SNMP-MIB>

=item F<NET-SNMP-EXTEND-MIB>

=item F<NET-SNMP-TC>

=item F<HOST-RESOURCES-MIB>

=item Inherited Classes' MIBs

See L<SNMP::Info::Layer3> for its own MIB requirements.

=back

=head1 GLOBALS

These are methods that return scalar value from SNMP

=over

=item $ckp->vendor()

Returns C<svnApplianceManufacturer> in lowercase, else 'checkpoint'.

=item $ckp->model()

Returns C<svnApplianceProductName>, else the model type based on the
sysObjectOID translation.

=item $ckp->os()

Returns the OS extracted from C<sysDescr>.

=item $ckp->os_ver()

Returns C<svnVersion>, else the software version is extracted from
C<sysDescr>, along with the Net-SNMP version.

=item $ckp->uptime()

Returns the system uptime instead of the agent uptime.
NOTE: discontinuity timers and other Time Stamp based objects
are based on agent uptime, so use orig_uptime().

=item $ckp->serial()

Returns <svnApplianceSerialNumber>, else the serial number of the
device if the SNMP server is configured as indicated previously.
Returns '' in other case.

=item $ckp->layers()

Return '01001100'.

=back

=head2 Globals imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3> for details.

=head1 TABLE ENTRIES

These are methods that return tables of information in the form of a reference
to a hash.

=head2 Overrides

=over

=item $ckp->i_ignore()

Returns reference to hash.  Increments value of IID if port is to be ignored.

Ignores loopback

=back

=head2 Table Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3> for details.

=head1 NOTES

If your device is not recognized by SNMP::Info as being in the class
L<SNMP::Info::Layer3::CheckPoint> you might need additional snmp
configuration on the CheckPoint device.

In order to cause SNMP::Info to classify your device into this class, it
may be necessary to put a configuration line into your F<snmpd.conf>
similar to

  sysobjectid .1.3.6.1.4.1.8072.3.2.N

where N is the object ID for your OS from the C<NET-SNMP-TC> MIB (or
255 if not listed).  Some Net-SNMP installations default to an
incorrect return value for C<system.sysObjectId>.

In order to recognize a Net-SNMP device as Layer3, it may be necessary
to put a configuration line similar to

  sysservices 76

in your F<snmpd.conf>.

=cut
