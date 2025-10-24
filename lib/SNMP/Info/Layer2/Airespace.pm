# SNMP::Info::Layer2::Airespace - Cisco Airespace无线控制器SNMP接口模块
# 本模块提供对Cisco Airespace无线控制器的SNMP信息获取功能
# 支持Cisco无线控制器的网络管理，包括802.11n、LWAPP协议和无线客户端管理

# 版权信息
# Copyright (c) 2008 Eric Miller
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

package SNMP::Info::Layer2::Airespace;

use strict;
use warnings;
use Exporter;

# 导入Airespace相关的功能模块
use SNMP::Info::Bridge;       # 桥接功能
use SNMP::Info::CDP;          # Cisco CDP（Cisco Discovery Protocol）功能
use SNMP::Info::Airespace;    # Airespace专用功能

# 定义继承关系，继承Airespace、CDP和桥接功能
@SNMP::Info::Layer2::Airespace::ISA
    = qw/SNMP::Info::Airespace SNMP::Info::CDP SNMP::Info::Bridge Exporter/;
@SNMP::Info::Layer2::Airespace::EXPORT_OK = qw//;

our ( $VERSION, %FUNCS, %GLOBALS, %MIBS, %MUNGE );

$VERSION = '3.974000';

# 定义所需的MIB信息，合并基础、桥接、CDP、Airespace和LWAPP专用MIB
%MIBS = (
    %SNMP::Info::MIBS,                   # 基础MIB
    %SNMP::Info::Bridge::MIBS,           # 桥接MIB
    %SNMP::Info::CDP::MIBS,              # Cisco CDP MIB
    %SNMP::Info::Airespace::MIBS,        # Airespace专用MIB
    'CISCO-LWAPP-DOT11-CLIENT-MIB' =>
        'cldcClientCurrentTxRateSet',    # Cisco LWAPP 802.11客户端MIB
    'CISCO-LWAPP-DOT11-MIB' =>
        'cldHtDot11nChannelBandwidth',    # Cisco LWAPP 802.11 MIB
    'CISCO-LWAPP-AP-MIB' => 'cLApIfMacAddress',    # Cisco LWAPP接入点MIB
);

# 定义全局变量，合并基础、桥接、CDP和Airespace全局变量
%GLOBALS = (
    %SNMP::Info::GLOBALS,                          # 基础全局变量
    %SNMP::Info::Bridge::GLOBALS,                  # 桥接全局变量
    %SNMP::Info::CDP::GLOBALS,                     # Cisco CDP全局变量
    %SNMP::Info::Airespace::GLOBALS,               # Airespace全局变量
);

# 定义函数映射，合并基础、桥接、CDP、Airespace和LWAPP专用函数
%FUNCS = (
    %SNMP::Info::FUNCS,                            # 基础函数
    %SNMP::Info::Bridge::FUNCS,                    # 桥接函数
    %SNMP::Info::CDP::FUNCS,                       # Cisco CDP函数
    %SNMP::Info::Airespace::FUNCS,                 # Airespace函数

    # CISCO-LWAPP-AP-MIB::cLApTable - Cisco LWAPP接入点表
    'ap_if_mac' => 'cLApIfMacAddress',             # Airespace接入点接口MAC地址

    # CISCO-LWAPP-DOT11-CLIENT-MIB::cldcClientTable - Cisco LWAPP 802.11客户端表
    'client_txrate' => 'cldcClientCurrentTxRateSet',    # Airespace客户端当前传输速率
    'cd11_proto'    => 'cldcClientProtocol',            # Airespace客户端协议
    'cd11_rateset'  => 'cldcClientDataRateSet',         # Airespace客户端数据速率集

# CISCO-LWAPP-DOT11-MIB::cldHtMacOperationsTable - Cisco LWAPP 802.11 HT MAC操作表
    'cd11n_ch_bw' => 'cldHtDot11nChannelBandwidth',    # Airespace 802.11n信道带宽
);

# 定义数据转换函数，合并基础、桥接、CDP、Airespace和LWAPP专用转换函数
%MUNGE = (
    %SNMP::Info::MUNGE,                                # 基础转换函数
    %SNMP::Info::Bridge::MUNGE,                        # 桥接转换函数
    %SNMP::Info::CDP::MUNGE,                           # Cisco CDP转换函数
    %SNMP::Info::Airespace::MUNGE,                     # Airespace转换函数
    'ap_if_mac'    => \&SNMP::Info::munge_mac,    # Airespace接入点接口MAC地址转换
    'cd11n_ch_bw'  => \&munge_cd11n_ch_bw,        # Airespace 802.11n信道带宽转换
    'cd11_rateset' => \&munge_cd11_rateset,       # Airespace客户端速率集转换
    'cd11_proto'   => \&munge_cd11_proto,         # Airespace客户端协议转换
);

# 802.11n调制编码方案（MCS）索引表
# 定义不同信道带宽下的MCS索引对应的数据传输速率（Mbps）
my $mcs_index = {

    # 20MHz信道带宽的MCS索引表
    20 => {
        m0  => '6.5',      # MCS 0: 6.5 Mbps
        m1  => '13',       # MCS 1: 13 Mbps
        m2  => '19.5',     # MCS 2: 19.5 Mbps
        m3  => '26',       # MCS 3: 26 Mbps
        m4  => '39',       # MCS 4: 39 Mbps
        m5  => '52',       # MCS 5: 52 Mbps
        m6  => '58.5',     # MCS 6: 58.5 Mbps
        m7  => '65',       # MCS 7: 65 Mbps
        m8  => '13',       # MCS 8: 13 Mbps (2x2 MIMO)
        m9  => '26',       # MCS 9: 26 Mbps (2x2 MIMO)
        m10 => '39',       # MCS 10: 39 Mbps (2x2 MIMO)
        m11 => '52',       # MCS 11: 52 Mbps (2x2 MIMO)
        m12 => '78',       # MCS 12: 78 Mbps (2x2 MIMO)
        m13 => '104',      # MCS 13: 104 Mbps (2x2 MIMO)
        m14 => '117',      # MCS 14: 117 Mbps (2x2 MIMO)
        m15 => '130',      # MCS 15: 130 Mbps (2x2 MIMO)
        m16 => '19.5',     # MCS 16: 19.5 Mbps (3x3 MIMO)
        m17 => '39',       # MCS 17: 39 Mbps (3x3 MIMO)
        m18 => '58.5',     # MCS 18: 58.5 Mbps (3x3 MIMO)
        m19 => '78',       # MCS 19: 78 Mbps (3x3 MIMO)
        m20 => '117',      # MCS 20: 117 Mbps (3x3 MIMO)
        m21 => '156',      # MCS 21: 156 Mbps (3x3 MIMO)
        m22 => '175.5',    # MCS 22: 175.5 Mbps (3x3 MIMO)
        m23 => '195',      # MCS 23: 195 Mbps (3x3 MIMO)

        # 这是802.11a绑定信道的特殊处理
        m108 => '108',     # 802.11a绑定信道: 108 Mbps
    },

    # 40MHz信道带宽的MCS索引表
    40 => {
        m0  => '15',       # MCS 0: 15 Mbps
        m1  => '30',       # MCS 1: 30 Mbps
        m2  => '45',       # MCS 2: 45 Mbps
        m3  => '60',       # MCS 3: 60 Mbps
        m4  => '90',       # MCS 4: 90 Mbps
        m5  => '120',      # MCS 5: 120 Mbps
        m6  => '135',      # MCS 6: 135 Mbps
        m7  => '157.5',    # MCS 7: 157.5 Mbps
        m8  => '30',       # MCS 8: 30 Mbps (2x2 MIMO)
        m9  => '60',       # MCS 9: 60 Mbps (2x2 MIMO)
        m10 => '90',       # MCS 10: 90 Mbps (2x2 MIMO)
        m11 => '120',      # MCS 11: 120 Mbps (2x2 MIMO)
        m12 => '180',      # MCS 12: 180 Mbps (2x2 MIMO)
        m13 => '240',      # MCS 13: 240 Mbps (2x2 MIMO)
        m14 => '270',      # MCS 14: 270 Mbps (2x2 MIMO)
        m15 => '300',      # MCS 15: 300 Mbps (2x2 MIMO)
        m16 => '45',       # MCS 16: 45 Mbps (3x3 MIMO)
        m17 => '90',       # MCS 17: 90 Mbps (3x3 MIMO)
        m18 => '135',      # MCS 18: 135 Mbps (3x3 MIMO)
        m19 => '180',      # MCS 19: 180 Mbps (3x3 MIMO)
        m20 => '270',      # MCS 20: 270 Mbps (3x3 MIMO)
        m21 => '360',      # MCS 21: 360 Mbps (3x3 MIMO)
        m22 => '405',      # MCS 22: 405 Mbps (3x3 MIMO)
        m23 => '450',      # MCS 23: 450 Mbps (3x3 MIMO)
    }
};

# 获取Airespace设备的操作系统信息
# 返回固定的Cisco操作系统标识
sub os {
    return 'cisco';
}

# 获取Airespace设备的厂商信息
# 返回固定的Cisco厂商标识
sub vendor {
    return 'cisco';
}

# 获取Airespace设备的型号信息
# 从Airespace型号信息中获取设备型号
sub model {
    my $airespace = shift;

    # 获取Airespace型号信息
    my $model = $airespace->airespace_model();
    return unless defined $model;

    return $model;
}

# 获取Airespace设备的802.11客户端MAC地址信息
# 从信号强度索引中提取客户端MAC地址
sub cd11_mac {
    my $airespace = shift;

    # 获取802.11客户端信号强度信息
    my $cd11_sigstrength = $airespace->cd11_sigstrength();

    my $ret = {};

    # 遍历所有信号强度索引，提取MAC地址
    foreach my $idx ( keys %$cd11_sigstrength ) {

        # 将点分十进制格式的索引转换为MAC地址格式（冒号分隔的十六进制）
        my $mac = join( ":", map { sprintf "%02x", $_ } split /\./, $idx );
        $ret->{$idx} = $mac;
    }
    return $ret;
}

# 获取Airespace设备的802.11客户端传输速率信息
# 处理不同格式的传输速率数据，包括数字速率和MCS索引
sub cd11_txrate {
    my $airespace = shift;

    # 获取客户端传输速率信息
    my $rates = $airespace->client_txrate() || {};

    # 获取客户端协议信息
    my $protos = $airespace->cd11_proto() || {};

    # 获取802.11n信道带宽信息
    my $bws = $airespace->cd11n_ch_bw() || {};

    my $cd11_txrate = {};

    # 遍历所有传输速率索引
    foreach my $idx ( keys %$rates ) {
        my $rate = $rates->{$idx} || '0.0';

        # 处理数字格式的传输速率
        if ( $rate =~ /^\d+/ ) {
            $cd11_txrate->{$idx} = [ $rate * 1.0 ];
        }

        # 处理MCS索引格式的传输速率
        elsif ( $rate =~ /^m/ ) {
            my $band = $protos->{$idx};
            my $bw   = $bws->{$band};

            # 从MCS索引表中查找对应的传输速率
            # 注意：如果遇到未实现的索引/速率，目前简单返回"0.0"
            $cd11_txrate->{$idx} = [ $mcs_index->{$bw}->{$rate} || '0.0' ];
        }

        # 处理其他格式的传输速率
        else {
            $cd11_txrate->{$idx} = [$rate];
        }
    }
    return $cd11_txrate;
}

# 转换802.11n信道带宽数据
# 将信道带宽字符串转换为数值（20或40）
sub munge_cd11n_ch_bw {
    my $bw = shift;

    # 如果包含"forty"字符串，返回40MHz
    if ( $bw =~ /forty/ ) {
        return 40;
    }

    # 默认返回20MHz
    return 20;
}

# 转换802.11协议数据
# 将协议字符串转换为数值标识
sub munge_cd11_proto {
    my $bw = shift;

    # 如果是802.11n 5GHz，返回2
    return 2 if ( $bw eq 'dot11n5' );

    # 默认返回1（2.4GHz）
    return 1;
}

# 转换802.11速率集数据
# 将逗号分隔的速率字符串转换为数组
sub munge_cd11_rateset {
    my $rates = shift;

    # 按逗号分割速率字符串，转换为浮点数数组
    return [ map { $_ * 1.0 } split /,/, $rates ];
}

# 获取Airespace设备的接口MAC地址信息
# Cisco通过CISCO-LWAPP-AP-MIB::cLApIfMacAddress提供接入点的以太网MAC地址
# 这在Cisco收购前是不可用的
sub i_mac {
    my $airespace = shift;
    my $partial   = shift;

    # 获取接口索引信息
    my $i_index = $airespace->i_index($partial) || {};

    # 获取接入点接口MAC地址信息
    my $ap_mac = $airespace->ap_if_mac() || {};

    # 获取基础接口MAC地址信息
    my $i_mac = $airespace->SUPER::i_mac() || {};

    # 遍历所有接口索引
    foreach my $iid ( keys %$i_index ) {
        my $index = $i_index->{$iid};
        next unless defined $index;

        # 检查索引是否为MAC地址格式
        if ( $index =~ /(?:[0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}/ ) {

            # 移除MAC地址后的数字后缀
            $index =~ s/\.\d+$//;
            next unless defined $index;

            # 将MAC地址转换为点分十进制格式
            my $sys_mac = join( '.', map { hex($_) } split( ':', $index ) );

            # 从接入点MAC地址表中获取对应的MAC地址
            my $mac = $ap_mac->{$sys_mac};
            $i_mac->{$iid} = $mac;
        }
    }
    return $i_mac;
}

1;
__END__

=head1 NAME

SNMP::Info::Layer2::Airespace - SNMP Interface to Cisco (Airespace) Wireless
Controllers

=head1 AUTHOR

Eric Miller

=head1 SYNOPSIS

    #Let SNMP::Info determine the correct subclass for you.

    my $airespace = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myswitch',
                          Community   => 'public',
                          Version     => 2
                        )

    or die "Can't connect to DestHost.\n";

    my $class = $airespace->class();
    print " Using device sub class : $class\n";

=head1 DESCRIPTION

Provides abstraction to the configuration information obtainable from
Cisco (Airespace) Wireless Controllers through SNMP.

=head2 Inherited Classes

=over

=item SNMP::Info::Airespace

=item SNMP::Info::CDP

=item SNMP::Info::Bridge

=back

=head2 Required MIBs

=over

=item F<CISCO-LWAPP-DOT11-CLIENT-MIB>

=item F<CISCO-LWAPP-DOT11-MIB>

=item F<CISCO-LWAPP-AP-MIB>

=item Inherited Classes' MIBs

See L<SNMP::Info::Airespace/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::CDP/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::Bridge/"Required MIBs"> for its own MIB requirements.

=back

=head1 GLOBALS

These are methods that return scalar value from SNMP

=over

=item $airespace->vendor()

Returns 'cisco'

=item $airespace->os()

Returns 'cisco'

=item $airespace->model()

(C<agentInventoryMachineModel>)

=back

=head2 Global Methods imported from SNMP::Info::Airespace

See documentation in L<SNMP::Info::Airespace/"GLOBALS"> for details.

=head2 Global Methods imported from SNMP::Info::CDP

See documentation in L<SNMP::Info::CDP/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::Bridge

See documentation in L<SNMP::Info::Bridge/"GLOBALS"> for details.

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=over

=item cd11_mac()

Returns client radio interface MAC addresses.

=item cd11_txrate()

Returns client transmission speed in Mbs.

=back

=head2 Overrides

=over

=item i_mac()

Adds AP Ethernet MAC as port mac on radio ports from C<CISCO-LWAPP-AP-MIB>.

=back

=head2 Table Methods imported from SNMP::Info::Airespace

See documentation in L<SNMP::Info::Airespace/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::CDP

See documentation in L<SNMP::Info::CDP/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::Bridge

See documentation in L<SNMP::Info::Bridge/"TABLE METHODS"> for details.

=head1 Data Munging Callback Subroutines

=over

=item munge_cd11n_ch_bw()

Converts 802.11n channel bandwidth to either 20 or 40.

=item munge_cd11_proto()

Converts 802.11n 2.4Ghz to 1 and 5Ghz to 2 to correspond to the
(C<cldHtMacOperationsTable>) index.

=item munge_cd11_rateset()

Converts rate set to array.

=back

=cut
