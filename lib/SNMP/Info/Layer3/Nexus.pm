# SNMP::Info::Layer3::Nexus - Cisco Nexus交换机SNMP接口模块
# 本模块提供对Cisco Nexus系列交换机的SNMP信息获取功能
# 支持Nexus数据中心交换机的网络管理和监控

# 版权信息
# Copyright (c) 2014 Eric Miller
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

package SNMP::Info::Layer3::Nexus;

use strict;
use warnings;
use Exporter;

# 导入Nexus相关的功能模块
use SNMP::Info::Layer3::CiscoSwitch;    # Cisco交换机三层功能

our ( $VERSION, %GLOBALS, %MIBS, %FUNCS, %MUNGE );

# 注意：@ISA中排在最前面的项目具有优先级
# 定义继承关系，继承Cisco交换机功能
@SNMP::Info::Layer3::Nexus::ISA = qw/
    SNMP::Info::Layer3::CiscoSwitch
    Exporter
    /;

@SNMP::Info::Layer3::Nexus::EXPORT_OK = qw//;

$VERSION = '3.974000';

# 注意：顺序创建优先级
#       例如：v_name在Bridge.pm和CiscoVTP.pm中都存在
#       Bridge从Layer3和CiscoStpExtensions调用
#       所以我们希望CiscoVTP排在最后以获得正确的方法
# @ISA的顺序应该与这些顺序相反

# 定义所需的MIB信息，合并Cisco交换机MIB和Nexus专用MIB
%MIBS = (
    %SNMP::Info::Layer3::CiscoSwitch::MIBS,
    'CISCO-ENTITY-VENDORTYPE-OID-MIB' => 'cevMIBObjects',    # Cisco实体厂商类型MIB
    'CISCO-CONTEXT-MAPPING-MIB'       =>
        'cContextMappingMIBObjects',                         # Cisco上下文映射MIB
);

# 定义全局变量，合并Cisco交换机全局变量和Nexus专用全局变量
%GLOBALS = (
    %SNMP::Info::Layer3::CiscoSwitch::GLOBALS,
    'mac' => 'dot1dBaseBridgeAddress',                       # Nexus基础桥接地址
);

# 定义函数映射，合并Cisco交换机函数和Nexus专用函数
%FUNCS = (
    %SNMP::Info::Layer3::CiscoSwitch::FUNCS,
    'vrf_name' => 'cContextMappingVrfName',                  # VRF名称映射
);

# 定义数据转换函数，合并Cisco交换机转换函数
%MUNGE = ( %SNMP::Info::Layer3::CiscoSwitch::MUNGE, );

# 获取Nexus设备的操作系统信息
# 返回固定的NX-OS操作系统标识
sub os {
    return 'nx-os';
}

# 获取Nexus设备的操作系统版本
# 从系统描述中提取版本信息
sub os_ver {
    my $nexus = shift;

    # 获取系统描述信息
    my $descr = $nexus->description();

    # 尝试从描述中提取版本信息
    # 格式通常为："产品名称, Version 版本号, 其他信息"
    return $1 if ( $descr =~ /\),\s+Version\s+(.+?),/ );

    # 如果无法提取版本，返回完整描述
    return $descr;
}

# 获取机箱的SNMP ID
# 从实体MIB中查找机箱实体，返回最顶层的机箱SNMP ID
sub _get_snmpid_chassis {
    my $self     = shift;
    my $funcname = ( caller(0) )[3];    # 获取当前子程序名称，包括包名，用于调试日志

    my $snmpid_chassis;
    my $position;

    # 获取实体类别信息
    my $entity_entry = $self->e_class;

    # 遍历所有实体条目，查找机箱实体
    for ( keys %$entity_entry ) {

        # 按类别过滤（机箱类别是3，但如果正确加载了MIB，应该得到翻译的文本值）
        if (   ( $entity_entry->{$_} eq 'chassis' )
            or ( $entity_entry->{$_} eq '3' ) )
        {
            # 调试输出：找到机箱实体
            printf( "%s - chassis with id %s found, position %s\n",
                $funcname, $_, $self->e_pos->{$_} )
                if $self->debug();

            # 选择最顶层的机箱（位置值最小的）
            if ( !defined $position || $self->e_pos->{$_} < $position ) {
                $snmpid_chassis = $_;
                $position       = $self->e_pos->{$_};
            }
        }
    }

    # 调试输出：选择的机箱信息
    if ( defined $snmpid_chassis && defined $position ) {
        printf( " %s - chassis with id %s, position %s selected\n",
            $funcname, $snmpid_chassis, $position )
            if $self->debug();
    }
    else {
        printf( " %s - no chassis found\n", $funcname ) if $self->debug();
    }

    # 返回机箱的SNMP ID
    return $snmpid_chassis;
}

# 获取Nexus设备的序列号
# 从ENTITY-MIB中获取机箱的序列号
sub serial {
    my $nexus          = shift;
    my $snmpid_chassis = $nexus->_get_snmpid_chassis;

    # 如果找到机箱SNMP ID，返回对应的序列号
    return $nexus->e_serial($snmpid_chassis)->{$snmpid_chassis}
        if defined $snmpid_chassis;

    # 如果未找到机箱，返回undef
    return;
}

# 获取Nexus设备的型号信息
# sysObjectID返回CISCO-ENTITY-VENDORTYPE-OID-MIB中条目的IID
# 查找并返回型号信息
sub model {
    my $nexus = shift;
    my $id    = $nexus->id();

    # 检查设备是否支持sysObjectID
    unless ( defined $id ) {
        print
            " SNMP::Info::Layer3::Nexus::model() - Device does not support sysObjectID\n"
            if $nexus->debug();
        return;
    }

    # 使用SNMP对象ID翻译功能获取型号名称
    my $model = &SNMP::translateObj($id);

    # 如果翻译失败，返回原始ID
    return $id unless defined $model;

    # 移除cevChassis前缀，提高可读性
    $model =~ s/^cevChassis//i;
    return $model;
}

# 获取LLDP本地端口描述信息
# NX-OS 6似乎将lldpLocPortDesc的数据与lldpLocPortId的数据交换了
# 所以重新映射以使主要的LLDP模块正常工作
# NX-OS 7按预期工作
sub lldp_lport_desc {
    my $nexus = shift;
    my $osver = $nexus->os_ver();

    # 检查操作系统版本
    if ( defined($osver) ) {

        # 如果是NX-OS 6.x版本，使用lldp_lport_id方法
        if ( $osver =~ /^6.*/ ) {
            return $nexus->SUPER::lldp_lport_id();
        }
    }

    # 其他版本使用标准的lldp_lport_desc方法
    return $nexus->SUPER::lldp_lport_desc();
}

# 获取IP地址表
# 报告的NX-OS 6.x版本不使用IPv4地址作为索引
# 重写ipAddrTable中的方法
sub ip_table {
    my $nexus         = shift;
    my $orig_ip_table = $nexus->SUPER::ip_table();

    my %ip_table;

    # 遍历原始IP表，构建IP地址到IP地址的映射
    foreach my $iid ( keys %$orig_ip_table ) {
        my $ip = $orig_ip_table->{$iid};
        next unless defined $ip;

        $ip_table{$ip} = $ip;
    }

    # 添加本地地址（UDP套接字使用的地址）
    my $local_addrs = $nexus->_local_addr();
    foreach my $addr ( keys %$local_addrs ) {
        $ip_table{$addr} = $addr unless exists $ip_table{$addr};
    }

    # 返回IP地址表
    # 键：IP地址，值：IP地址
    return \%ip_table;
}

# 获取IP地址索引映射
# 将IP表映射到接口索引
sub ip_index {
    my $nexus         = shift;
    my $orig_ip_table = $nexus->SUPER::ip_table();
    my $orig_ip_index = $nexus->SUPER::ip_index();

    my %ip_index;

    # 遍历原始IP表和索引，构建IP地址到接口索引的映射
    foreach my $iid ( keys %$orig_ip_table ) {
        my $ip    = $orig_ip_table->{$iid};
        my $index = $orig_ip_index->{$iid};

        next unless ( defined $ip && defined $index );

        $ip_index{$ip} = $index;
    }

    # 为本地地址添加接口索引0（如果不存在）
    my $local_addrs = $nexus->_local_addr();
    foreach my $addr ( keys %$local_addrs ) {
        $ip_index{$addr} = 0 unless exists $ip_index{$addr};
    }

    # 返回IP地址索引映射表
    # 键：IP地址，值：接口索引
    return \%ip_index;
}

# 获取IP地址子网掩码
# 给出IP表条目的子网掩码设置
sub ip_netmask {
    my $nexus           = shift;
    my $orig_ip_table   = $nexus->SUPER::ip_table();
    my $orig_ip_netmask = $nexus->SUPER::ip_netmask();

    my %ip_netmask;

    # 遍历原始IP表和子网掩码，构建IP地址到子网掩码的映射
    foreach my $iid ( keys %$orig_ip_table ) {
        my $ip      = $orig_ip_table->{$iid};
        my $netmask = $orig_ip_netmask->{$iid};

        next unless ( defined $ip && defined $netmask );

        $ip_netmask{$ip} = $netmask;
    }

    # 为本地地址添加子网掩码（如果不存在）
    my $local_addrs = $nexus->_local_addr();
    foreach my $addr ( keys %$local_addrs ) {
        $ip_netmask{$addr} = $local_addrs->{$addr}
            unless exists $ip_netmask{$addr};
    }

    # 返回IP地址子网掩码映射表
    # 键：IP地址，值：子网掩码
    return \%ip_netmask;
}

# 获取IP地址广播地址
# 给出IP表条目的广播地址
sub ip_broadcast {
    my $nexus             = shift;
    my $orig_ip_table     = $nexus->SUPER::ip_table();
    my $orig_ip_broadcast = $nexus->SUPER::ip_broadcast();

    my %ip_broadcast;

    # 遍历原始IP表和广播地址，构建IP地址到广播地址的映射
    foreach my $iid ( keys %$orig_ip_table ) {
        my $ip        = $orig_ip_table->{$iid};
        my $broadcast = $orig_ip_broadcast->{$iid};

        next unless ( defined $ip && defined $broadcast );

        $ip_broadcast{$ip} = $broadcast;
    }

    # 为本地地址添加广播地址（如果不存在）
    my $local_addrs = $nexus->_local_addr();
    foreach my $addr ( keys %$local_addrs ) {
        $ip_broadcast{$addr} = $addr unless exists $ip_broadcast{$addr};
    }

    # 返回IP地址广播地址映射表
    # 键：IP地址，值：广播地址
    return \%ip_broadcast;
}

# 获取本地地址信息
# 从UDP本地地址表中获取有效的本地IP地址
# 用于确定设备上可能的VPC Keepalive IP地址
sub _local_addr {
    my $nexus       = shift;
    my $listen_addr = $nexus->udpLocalAddress() || {};
    my %local_addr;

    # 遍历所有UDP监听地址
    foreach my $sock ( keys %$listen_addr ) {
        my $addr = $listen_addr->{$sock};

        # 跳过本地回环地址
        next if ( $addr =~ /^127\./ );    # localhost

        # 跳过通配符地址
        next if ( $addr eq '0.0.0.0' );    # "any"

        # 跳过多播和实验地址（D类和E类地址空间）
        next
            if ( $addr =~ /^(\d+)\./ and $1 ge 224 )
            ;    # Class D or E space: Multicast or Experimental

        # 添加有效的本地地址，使用虚构的子网掩码
        $local_addr{$addr} = '255.255.255.255';    # Fictional netmask
    }

    # 返回本地地址哈希表
    # 键：IP地址，值：子网掩码
    return \%local_addr;
}

1;
__END__

=head1 NAME

SNMP::Info::Layer3::Nexus - SNMP Interface to Cisco Nexus Switches running
NX-OS

=head1 AUTHOR

Eric Miller

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $nexus = new SNMP::Info(
						AutoSpecify => 1,
						Debug       => 1,
						# These arguments are passed directly to SNMP::Session
						DestHost    => 'myswitch',
						Community   => 'public',
						Version     => 2
						)
	or die "Can't connect to DestHost.\n";

 my $class      = $nexus->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

Abstraction subclass for Cisco Nexus Switches running NX-OS.

For speed or debugging purposes you can call the subclass directly, but not
after determining a more specific class using the method above.

 my $nexus = new SNMP::Info::Layer3::Nexus(...);

=head2 Inherited Classes

=over

=item SNMP::Info::Layer3::CiscoSwitch

=back

=head2 Required MIBs

=over

=item F<CISCO-ENTITY-VENDORTYPE-OID-MIB>

=item F<CISCO-CONTEXT-MAPPING-MIB>

=back

=over

=item Inherited Classes' MIBs

See L<SNMP::Info::Layer3::CiscoSwitch/"Required MIBs"> for its own MIB
requirements.

=back

=head1 GLOBALS

These are methods that return a scalar value from SNMP

=over

=item $nexus->os()

Returns C<'nx-os'>

=item $nexus->os_ver()

Returns operating system version extracted from C<sysDescr>.

=item $nexus->serial()

Returns the serial number of the chassis from F<ENTITY-MIB>.

=item $nexus->model()

Tries to reference $nexus->id() to F<CISCO-ENTITY-VENDORTYPE-OID-MIB>

Removes C<'cevChassis'> for readability.

=item $nexus->mac()

C<dot1dBaseBridgeAddress>

=back

=head2 Overrides

=head3 IP Address Table

Each entry in this table is an IP address in use on this device.  Some
versions do not index the table with the IPv4 address in accordance with
the MIB definition, these overrides correct that behavior.

Also, the table is augmented with IP addresses in use by UDP sockets on the
device, as determined by checking F<RFC1213-MIB::udpLocalAddress>. Valid
addresses from this table (any IPv4 that is not localhost, 0.0.0.0, Class D
(multicast) or Class E (experimental) are added as a /32 on interface ID 0.
This is a workaround to determine possible VPC Keepalive IP addresses on the
device, which are probably advertised by CDP/LLDP to neighbors.

=over

=item $nexus->ip_index()

Maps the IP Table to the IID

(C<ipAdEntIfIndex>)

=item $nexus->ip_table()

Maps the Table to the IP address

(C<ipAdEntAddr>)

=item $nexus->ip_netmask()

Gives netmask setting for IP table entry.

(C<ipAdEntNetMask>)

=item $nexus->ip_broadcast()

Gives broadcast address for IP table entry.

(C<ipAdEntBcastAddr>)

=item $nexus->lldp_lport_desc()

On nx-os 6 only this will return data from C<lldpLocPortId> instead of
the expected C<lldpLocPortDesc>. For all other nx-os versions uses the
function from L<SNMP::Info::LLDP>.

=back

=head2 Globals imported from SNMP::Info::Layer3::CiscoSwitch

See documentation in L<SNMP::Info::Layer3::CiscoSwitch/"GLOBALS"> for details.

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=head2 Table Methods imported from SNMP::Info::Layer3::CiscoSwitch

See documentation in L<SNMP::Info::Layer3::CiscoSwitch/"TABLE METHODS"> for
details.

=cut
