# SNMP::Info::CiscoVTP
#
# Copyright (c) 2008 Max Baker changes from version 0.8 and beyond.
#
# Copyright (c) 2003 Regents of the University of California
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

package SNMP::Info::CiscoVTP;

# Cisco VTP模块 - 提供对Cisco VLAN管理MIB的SNMP接口
# 用于获取Cisco设备的VLAN和VTP域成员信息

use strict;
use warnings;
use Exporter;
use SNMP::Info;

@SNMP::Info::CiscoVTP::ISA       = qw/SNMP::Info Exporter/;
@SNMP::Info::CiscoVTP::EXPORT_OK = qw//;

our ( $VERSION, %MIBS, %FUNCS, %GLOBALS, %MUNGE );

$VERSION = '3.974000';

# MIB模块定义 - Cisco VTP相关的MIB模块
%MIBS = (
    'CISCO-VTP-MIB'             => 'vtpVlanName',          # VTP MIB
    'CISCO-VLAN-MEMBERSHIP-MIB' => 'vmMembershipEntry',    # VLAN成员关系MIB
    'CISCO-VLAN-IFTABLE-RELATIONSHIP-MIB' =>
        'cviRoutedVlanIfIndex',                            # VLAN接口表关系MIB
);

# 全局变量定义 - Cisco VTP的全局SNMP对象
%GLOBALS = (
    'vtp_version'          => 'vtpVersion',                   # VTP版本
    'vtp_maxstore'         => 'vtpMaxVlanStorage',            # VTP最大VLAN存储
    'vtp_notify'           => 'vtpNotificationsEnabled',      # VTP通知启用
    'vtp_notify_create'    => 'vtpVlanCreatedNotifEnabled',   # VTP VLAN创建通知启用
    'vtp_notify_delete'    => 'vtpVlanDeletedNotifEnabled',   # VTP VLAN删除通知启用
    'vtp_trunk_set_serial' => 'vlanTrunkPortSetSerialNo',     # VLAN中继端口设置序列号
);

# 功能函数定义 - Cisco VTP相关的SNMP查询函数
%FUNCS = (

    # CISCO-VTP-MIB::managementDomainTable - 管理域表
    'vtp_d_name'      => 'managementDomainName',               # 管理域名称
    'vtp_d_mode'      => 'managementDomainLocalMode',          # 管理域本地模式
    'vtp_d_rev'       => 'managementDomainConfigRevNumber',    # 管理域配置修订号
    'vtp_d_updater'   => 'managementDomainLastUpdater',        # 管理域最后更新者
    'vtp_d_last'      => 'managementDomainLastChange',         # 管理域最后更改
    'vtp_d_status'    => 'managementDomainRowStatus',          # 管理域行状态
    'vtp_d_tftp'      => 'managementDomainTftpServer',         # 管理域TFTP服务器
    'vtp_d_tftp_path' => 'managementDomainTftpPathname',       # 管理域TFTP路径名
    'vtp_d_pruning'   => 'managementDomainPruningState',       # 管理域修剪状态
    'vtp_d_ver'       => 'managementDomainVersionInUse',       # 管理域使用版本

    # CISCO-VTP-MIB::vtpVlanTable - VTP VLAN表
    'v_state'    => 'vtpVlanState',                 # VLAN状态
    'v_type'     => 'vtpVlanType',                  # VLAN类型
    'v_name'     => 'vtpVlanName',                  # VLAN名称
    'v_mtu'      => 'vtpVlanMtu',                   # VLAN MTU
    'v_said'     => 'vtpVlanDot10Said',             # VLAN 802.10 SAID
    'v_ring'     => 'vtpVlanRingNumber',            # VLAN环号
    'v_bridge'   => 'vtpVlanBridgeNumber',          # VLAN网桥号
    'v_stp'      => 'vtpVlanStpType',               # VLAN STP类型
    'v_parent'   => 'vtpVlanParentVlan',            # VLAN父VLAN
    'v_trans1'   => 'vtpVlanTranslationalVlan1',    # VLAN转换VLAN1
    'v_trans2'   => 'vtpVlanTranslationalVlan2',    # VLAN转换VLAN2
    'v_btype'    => 'vtpVlanBridgeType',            # VLAN网桥类型
    'v_hop_are'  => 'vtpVlanAreHopCount',           # VLAN ARE跳数
    'v_hop_ste'  => 'vtpVlanSteHopCount',           # VLAN STE跳数
    'v_crf'      => 'vtpVlanIsCRFBackup',           # VLAN是否CRF备份
    'v_type_ext' => 'vtpVlanTypeExt',               # VLAN扩展类型
    'v_if'       => 'vtpVlanIfIndex',               # VLAN接口索引

    # CISCO-VLAN-MEMBERSHIP-MIB::vmMembershipTable - VLAN成员关系表
    'i_vlan_type' => 'vmVlanType',                  # VLAN类型
    'i_vlan2'     => 'vmVlan',                      # VLAN ID
    'i_vlan_stat' => 'vmPortStatus',                # 端口状态
    'i_vlan_1'    => 'vmVlans',                     # VLAN位图1（0-1023）
    'i_vlan_2'    => 'vmVlans2k',                   # VLAN位图2（1024-2047）
    'i_vlan_3'    => 'vmVlans3k',                   # VLAN位图3（2048-3071）
    'i_vlan_4'    => 'vmVlans4k',                   # VLAN位图4（3072-4095）

    # CISCO-VLAN-MEMBERSHIP-MIB::vmVoiceVlanTable - 语音VLAN表
    'i_voice_vlan' => 'vmVoiceVlanId',              # 语音VLAN ID

    # CISCO-VLAN-IFTABLE-RELATIONSHIP-MIB - VLAN接口表关系
    'v_cvi_if' => 'cviRoutedVlanIfIndex',           # 路由VLAN接口索引

    # CISCO-VTP-MIB::vlanTrunkPortTable - VLAN中继端口表
    'vtp_trunk_mgmt_dom' => 'vlanTrunkPortManagementDomain',   # 中继端口管理域
    'vtp_trunk_encaps_t' => 'vlanTrunkPortEncapsulationType',  # 中继端口封装类型
    'vtp_trunk_vlans'    => 'vlanTrunkPortVlansEnabled',       # 中继端口启用VLAN
    'vtp_trunk_vlans_2k' => 'vlanTrunkPortVlansEnabled2k',     # 中继端口启用VLAN 2k
    'vtp_trunk_vlans_3k' => 'vlanTrunkPortVlansEnabled3k',     # 中继端口启用VLAN 3k
    'vtp_trunk_vlans_4k' => 'vlanTrunkPortVlansEnabled4k',     # 中继端口启用VLAN 4k
    'vtp_trunk_native'   => 'vlanTrunkPortNativeVlan',         # 中继端口本机VLAN
    'i_pvid'             => 'vlanTrunkPortNativeVlan',         # 端口VLAN ID
    'vtp_trunk_rstat'    => 'vlanTrunkPortRowStatus',          # 中继端口行状态
    'vtp_trunk_dyn'      => 'vlanTrunkPortDynamicState',       # 中继端口动态状态
    'vtp_trunk_dyn_stat' => 'vlanTrunkPortDynamicStatus',      # 中继端口动态状态
    'vtp_trunk_vtp'      => 'vlanTrunkPortVtpEnabled',         # 中继端口VTP启用
    'vtp_trunk_encaps'   => 'vlanTrunkPortEncapsulationOperType', # 中继端口封装操作类型

    # TODO 如果需要，可以添加这些表
    # vtpEditControlTable - VTP编辑控制表
    # vtpVlanEditTable - VTP VLAN编辑表
    # vtpStatsTable - VTP统计表
);

# 数据转换函数定义 - Cisco VTP的数据格式化函数
%MUNGE = ();

# VLAN索引获取方法 - 获取VLAN索引映射
sub v_index {
    my $vtp     = shift;    # VTP对象
    my $partial = shift;    # 部分查询标志

    my $v_name = $vtp->v_name($partial);    # 获取VLAN名称
    my %v_index;
    foreach my $idx ( keys %$v_name ) {
        my ( $mgmtdomain, $vlan ) = split( /\./, $idx );    # 分割管理域和VLAN
        $v_index{$idx} = $vlan;                             # 设置VLAN索引映射
    }
    return \%v_index;                                       # 返回VLAN索引哈希
}

# 接口VLAN获取方法 - 获取接口的VLAN分配信息
sub i_vlan {
    my $vtp     = shift;                                    # VTP对象
    my $partial = shift;                                    # 部分查询标志

    my $port_vlan      = $vtp->vtp_trunk_native($partial) || {};  # 中继端口本机VLAN
    my $i_vlan         = $vtp->i_vlan2($partial)          || {};  # 接口VLAN
    my $trunk_dyn      = $vtp->vtp_trunk_dyn($partial)    || {};  # 中继动态状态
    my $trunk_dyn_stat = $vtp->vtp_trunk_dyn_stat($partial) || {};    # 中继动态状态

    my %i_vlans;

    # 获取访问端口
    foreach my $port ( keys %$i_vlan ) {
        my $vlan = $i_vlan->{$port};    # 获取端口VLAN
        next unless defined $vlan;

        $i_vlans{$port} = $vlan;        # 设置端口VLAN
    }

    # 获取中继端口
    foreach my $port ( keys %$port_vlan ) {
        my $vlan = $port_vlan->{$port};    # 获取端口VLAN
        next unless defined $vlan;

        # 启动并中继的端口应该有中继状态
        my $stat = $trunk_dyn_stat->{$port};

        # vtp_trunk_dyn_stat对关闭端口无用
        # 所以使用vtp_trunk_dyn来查看是否设置了中继
        my $dyn = $trunk_dyn->{$port};

        if (( $stat and $stat =~ /^trunking/ )    # 中继状态
            or ( $dyn
                and ( ( $dyn eq 'on' ) or ( $dyn eq 'onNoNegotiate' ) )
            )                                     # 动态中继
            )
        {
            $i_vlans{$port} = $vlan;              # 设置端口VLAN
        }
    }

    # 检查CISCO-VLAN-IFTABLE-RELATION-MIB
    # 用于传统Cisco路由器和Aironet

    my $v_cvi_if = $vtp->v_cvi_if();    # 获取VLAN接口关系
    if ( defined $v_cvi_if ) {

        # 转换 vlan.physical_interface -> iid
        #       到 iid -> vlan
        foreach my $i ( keys %$v_cvi_if ) {
            my ( $vlan, $phys ) = split( /\./, $i );    # 分割VLAN和物理接口
            my $iid = $v_cvi_if->{$i};                  # 获取接口索引

            $i_vlans{$iid} = $vlan;                     # 设置接口VLAN
        }
    }

    return \%i_vlans;                                   # 返回接口VLAN哈希
}

# 接口子接口获取方法 - 获取接口的子接口信息
sub i_subinterfaces {
    my $vtp    = shift;                                        # VTP对象
    my %i_subs = %{ $vtp->SUPER::i_subinterfaces() || {} };    # 调用父类方法

    # CISCO-VLAN-IFTABLE-RELATION-MIB
    # 用于传统Cisco路由器和Aironet

    my $v_cvi_if = $vtp->v_cvi_if();    # 获取VLAN接口关系
    if ( defined $v_cvi_if ) {

        # 转换 vlan.parent_physical_interface_iid -> iid
        #       到 iid -> [iid, iid, ...]
        foreach my $i ( keys %$v_cvi_if ) {
            my ( $vlan, $phys ) = split( /\./, $i );    # 分割VLAN和物理接口
            my $iid = $v_cvi_if->{$i};                  # 获取接口索引

            next unless $phys and $iid;                 # 跳过无效条目
            next if $phys == $iid;                      # 跳过自引用

            push @{ $i_subs{$phys} }, $iid;             # 添加子接口
        }
    }

    return \%i_subs;                                    # 返回子接口哈希
}

# 接口未标记VLAN获取方法 - 获取接口的未标记VLAN信息
sub i_untagged {
    my $vtp = shift;                                    # VTP对象
    my ($ifindex) = @_;                                 # 接口索引

    # 不能委托给i_vlan - vtp_trunk_dyn_stat对关闭端口无用
    # 所以使用vtp_trunk_dyn作为提示来使用i_pvid

    my $trunking
        = eval { $vtp->vtp_trunk_dyn($ifindex)->{$ifindex} };    # 获取中继动态状态
    if ( $trunking
        and ( ( $trunking eq 'on' ) or ( $trunking eq 'onNoNegotiate' ) )
        )                                                        # 中继启用
    {
        return $vtp->i_pvid(@_);                                 # 返回端口VLAN ID
    }
    else {
        return $vtp->i_vlan(@_);                                 # 返回接口VLAN
    }
}

# 接口VLAN成员关系获取方法 - 获取接口的VLAN成员关系
sub i_vlan_membership {
    my $vtp     = shift;    # VTP对象
    my $partial = shift;    # 部分查询标志

    my $ports_vlans = $vtp->vtp_trunk_vlans($partial) || {};    # 中继端口VLAN
    my $ports_vlans_2k
        = $vtp->vtp_trunk_vlans_2k($partial) || {};             # 中继端口VLAN 2k
    my $ports_vlans_3k
        = $vtp->vtp_trunk_vlans_3k($partial) || {};             # 中继端口VLAN 3k
    my $ports_vlans_4k
        = $vtp->vtp_trunk_vlans_4k($partial) || {};             # 中继端口VLAN 4k
    my $vtp_vlans      = $vtp->v_state();                       # VTP VLAN状态
    my $i_vlan         = $vtp->i_vlan2($partial)            || {};    # 接口VLAN
    my $trunk_dyn_stat = $vtp->vtp_trunk_dyn_stat($partial) || {};    # 中继动态状态
    my $trunk_dyn      = $vtp->vtp_trunk_dyn($partial)      || {};    # 中继动态状态
    my $i_voice_vlan   = $vtp->i_voice_vlan($partial)       || {};    # 语音VLAN

    my $i_vlan_membership = {};

    # 获取访问端口
    foreach my $port ( keys %$i_vlan ) {
        my $vlan = $i_vlan->{$port};      # 获取端口VLAN
        next unless defined $vlan;
        my $dyn = $trunk_dyn->{$port};    # 获取中继动态状态
        unless ( $dyn
            and ( ( $dyn eq 'on' ) or ( $dyn eq 'onNoNegotiate' ) ) )  # 非中继端口
        {
            push( @{ $i_vlan_membership->{$port} }, $vlan );    # 添加VLAN成员
        }
    }

    # 获取语音VLAN
    foreach my $port ( keys %$i_voice_vlan ) {
        my $vlan = $i_voice_vlan->{$port};                         # 获取语音VLAN
        next unless defined $vlan;
        next unless ( $vlan =~ m/[[:digit:]]+/ and $vlan < 4095 ); # 验证VLAN ID
        my $dyn = $trunk_dyn->{$port};                             # 获取中继动态状态
        unless ( $dyn
            and ( ( $dyn eq 'on' ) or ( $dyn eq 'onNoNegotiate' ) ) )  # 非中继端口
        {
            push( @{ $i_vlan_membership->{$port} }, $vlan );    # 添加VLAN成员
        }
    }

    # 获取中继端口
    my %oper_vlans;
    foreach my $iid ( keys %$vtp_vlans ) {
        my $vlan    = 0;
        my $vtp_dom = 0;
        my $state   = $vtp_vlans->{$iid};    # 获取VLAN状态
        next unless defined $state;
        next if $state !~ /operational/;     # 跳过非操作状态
        if ( $iid =~ /(\d+)\.(\d+)/ ) {
            $vtp_dom = $1;                   # 管理域
            $vlan    = $2;                   # VLAN ID
        }
        $oper_vlans{$vlan}++;                # 记录操作VLAN
    }

    foreach my $port ( keys %$ports_vlans ) {
        my $stat = $trunk_dyn_stat->{$port};    # 获取中继动态状态
        my $dyn  = $trunk_dyn->{$port};         # 获取中继动态状态
        if (( $stat and $stat =~ /^trunking/ )    # 中继状态
            or ( $dyn
                and ( ( $dyn eq 'on' ) or ( $dyn eq 'onNoNegotiate' ) )
            )                                     # 动态中继
            )
        {
            my $k     = 0;
            my $list1 = $ports_vlans->{$port}    || '0';    # VLAN列表1
            my $list2 = $ports_vlans_2k->{$port} || '0';    # VLAN列表2
            my $list3 = $ports_vlans_3k->{$port} || '0';    # VLAN列表3
            my $list4 = $ports_vlans_4k->{$port} || '0';    # VLAN列表4
            foreach my $list ( "$list1", "$list2", "$list3", "$list4" ) {
                my $offset = 1024 * $k++;                   # 计算偏移量
                next unless $list;
                my $vlanlist
                    = [ split( //, unpack( "B*", $list ) ) ];    # 解包二进制数据
                foreach my $vlan ( keys %oper_vlans ) {
                    next
                        if ( ( $vlan < $offset )
                        or ( $vlan - $offset > 1024 ) );         # 跳过超出范围的VLAN
                    push( @{ $i_vlan_membership->{$port} }, $vlan ) # 添加VLAN成员
                        if ( @$vlanlist[ $vlan - $offset ] );       # 检查VLAN位
                }
            }
        }
    }

    return $i_vlan_membership;    # 返回VLAN成员关系哈希
}

# 接口未标记VLAN成员关系获取方法 - 获取接口的未标记VLAN成员关系
sub i_vlan_membership_untagged {
    my $vtp     = shift;          # VTP对象
    my $partial = shift;          # 部分查询标志

    my $vlans             = $vtp->i_vlan($partial);    # 获取接口VLAN
    my $i_vlan_membership = {};
    foreach my $port ( keys %$vlans ) {
        my $vlan = $vlans->{$port};                         # 获取端口VLAN
        push( @{ $i_vlan_membership->{$port} }, $vlan );    # 添加VLAN成员
    }

    return $i_vlan_membership;                              # 返回VLAN成员关系哈希
}

# 设置接口端口VLAN ID方法 - 设置接口的端口VLAN ID
sub set_i_pvid {
    my $vtp = shift;                                        # VTP对象
    my ( $vlan_id, $ifindex ) = @_;                         # VLAN ID和接口索引

    return unless ( $vtp->_validate_vlan_param( $vlan_id, $ifindex ) ); # 验证参数

    my $native_vlan = $vtp->vtp_trunk_native($ifindex);    # 获取中继端口本机VLAN
    if ( defined $native_vlan ) {

        print
            "Changing native VLAN from $native_vlan->{$ifindex} to $vlan_id on IfIndex: $ifindex\n"
            if $vtp->debug();                              # 调试输出

        my $rv
            = $vtp->set_vtp_trunk_native( $vlan_id, $ifindex ); # 设置中继端口本机VLAN
        unless ($rv) {
            $vtp->error_throw(
                "Unable to change native VLAN to $vlan_id on IfIndex: $ifindex"
            );
            return;
        }
        return $rv;                                             # 返回结果
    }
    $vtp->error_throw("Can't find ifIndex: $ifindex - Is it a trunk port?")
        ;                                                       # 错误：找不到接口
    return;
}

# 设置接口VLAN方法 - 设置接口的VLAN
sub set_i_vlan {
    my $vtp = shift;                                            # VTP对象
    my ( $vlan_id, $ifindex ) = @_;                             # VLAN ID和接口索引

    return unless ( $vtp->_validate_vlan_param( $vlan_id, $ifindex ) ); # 验证参数

    my $i_vlan = $vtp->i_vlan2($ifindex);    # 获取接口VLAN
    if ( defined $i_vlan ) {

        print
            "Changing VLAN from $i_vlan->{$ifindex} to $vlan_id on IfIndex: $ifindex\n"
            if $vtp->debug();                # 调试输出

        my $rv = $vtp->set_i_vlan2( $vlan_id, $ifindex );    # 设置接口VLAN
        unless ($rv) {
            $vtp->error_throw(
                "Unable to change VLAN to $vlan_id on IfIndex: $ifindex");
            return;
        }
        return $rv;                                          # 返回结果
    }
    $vtp->error_throw("Can't find ifIndex: $ifindex - Is it an access port?")
        ;                                                    # 错误：找不到接口
    return;
}

# 设置接口未标记VLAN方法 - 设置接口的未标记VLAN
sub set_i_untagged {
    my $vtp = shift;                                         # VTP对象
    my ( $vlan_id, $ifindex ) = @_;                          # VLAN ID和接口索引

    # 不能委托给i_vlan - vtp_trunk_dyn_stat对关闭端口无用
    # 所以使用vtp_trunk_dyn作为提示来使用i_pvid

    my $trunking
        = eval { $vtp->vtp_trunk_dyn($ifindex)->{$ifindex} };    # 获取中继动态状态
    if ( $trunking
        and ( ( $trunking eq 'on' ) or ( $trunking eq 'onNoNegotiate' ) )
        )                                                        # 中继启用
    {
        return $vtp->set_i_pvid(@_);                             # 设置端口VLAN ID
    }
    else {
        return $vtp->set_i_vlan(@_);                             # 设置接口VLAN
    }
}

# 设置添加接口标记VLAN方法 - 添加接口的标记VLAN
sub set_add_i_vlan_tagged {
    my $vtp = shift;                   # VTP对象
    my ( $vlan_id, $ifindex ) = @_;    # VLAN ID和接口索引

    return unless ( $vtp->_validate_vlan_param( $vlan_id, $ifindex ) ); # 验证参数

    print "Adding VLAN: $vlan_id to ifIndex: $ifindex\n"
        if $vtp->debug();                                               # 调试输出

    my $trunk_serial  = $vtp->load_vtp_trunk_set_serial();    # 加载中继设置序列号
    my $trunk_members = $vtp->vtp_trunk_vlans($ifindex);      # 获取中继端口VLAN

    unless ( defined $trunk_members ) {
        $vtp->error_throw(
            "Can't find ifIndex: $ifindex - Is it a trunk port?")
            ;                                                 # 错误：找不到中继端口
        return;
    }

    my @member_list
        = split( //, unpack( "B*", $trunk_members->{$ifindex} ) );   # 解包二进制数据

    print "Original vlan list for ifIndex: $ifindex: @member_list \n"
        if $vtp->debug();                                            # 调试输出
    $member_list[$vlan_id] = '1';                                    # 设置VLAN位
    print "Modified vlan list for ifIndex: $ifindex: @member_list \n"
        if $vtp->debug();                                            # 调试输出
    my $new_list = pack( "B*", join( '', @member_list ) );           # 打包二进制数据

    # 添加VLAN到成员列表
    my $list_rv
        = $vtp->set_vtp_trunk_vlans( $new_list, $ifindex );    # 设置中继端口VLAN
    unless ($list_rv) {
        $vtp->error_throw(
            "Unable to add VLAN: $vlan_id to ifIndex: $ifindex member list");
        return;
    }

    # 确保没有其他SNMP管理器同时进行修改
    my $serial_rv = $vtp->set_vtp_trunk_set_serial($trunk_serial); # 设置中继设置序列号
    unless ($serial_rv) {
        $vtp->error_throw(
            "Unable to increment trunk set serial number - check configuration!"
        );
        return;
    }
    return 1;                                                      # 返回成功
}

# 设置移除接口标记VLAN方法 - 移除接口的标记VLAN
sub set_remove_i_vlan_tagged {
    my $vtp = shift;                                               # VTP对象
    my ( $vlan_id, $ifindex ) = @_;    # VLAN ID和接口索引

    return unless ( $vtp->_validate_vlan_param( $vlan_id, $ifindex ) ); # 验证参数

    print "Removing VLAN: $vlan_id from ifIndex: $ifindex\n"
        if $vtp->debug();                                               # 调试输出

    my $trunk_serial  = $vtp->load_vtp_trunk_set_serial();    # 加载中继设置序列号
    my $trunk_members = $vtp->vtp_trunk_vlans($ifindex);      # 获取中继端口VLAN

    unless ( defined $trunk_members ) {
        $vtp->error_throw(
            "Can't find ifIndex: $ifindex - Is it a trunk port?")
            ;                                                 # 错误：找不到中继端口
        return;
    }

    my @member_list
        = split( //, unpack( "B*", $trunk_members->{$ifindex} ) );   # 解包二进制数据

    print "Original vlan list for ifIndex: $ifindex: @member_list \n"
        if $vtp->debug();                                            # 调试输出
    $member_list[$vlan_id] = '0';                                    # 清除VLAN位
    print "Modified vlan list for ifIndex: $ifindex: @member_list \n"
        if $vtp->debug();                                            # 调试输出
    my $new_list = pack( "B*", join( '', @member_list ) );           # 打包二进制数据

    # 从成员列表中移除VLAN
    my $list_rv
        = $vtp->set_vtp_trunk_vlans( $new_list, $ifindex );    # 设置中继端口VLAN
    unless ($list_rv) {
        $vtp->error_throw(
            "Error: Unable to remove VLAN: $vlan_id from ifIndex: $ifindex member list"
        );
        return;
    }

    # 确保没有其他管理器同时进行修改
    my $serial_rv = $vtp->set_vtp_trunk_set_serial($trunk_serial); # 设置中继设置序列号
    unless ($serial_rv) {
        $vtp->error_throw(
            "Error: Unable to increment trunk set serial number - check configuration!"
        );
        return;
    }
    return 1;                                                      # 返回成功
}

#
# 这些是内部方法，未记录。不要直接使用。
#
# VLAN参数验证方法 - 验证VLAN参数的有效性
sub _validate_vlan_param {
    my $vtp = shift;                   # VTP对象
    my ( $vlan_id, $ifindex ) = @_;    # VLAN ID和接口索引

    # VID和ifIndex都应该是数字
    unless (defined $vlan_id
        and defined $ifindex
        and $vlan_id =~ /^\d+$/
        and $ifindex =~ /^\d+$/ )
    {
        $vtp->error_throw("Invalid parameter");    # 错误：无效参数
        return;
    }

    # 检查ifIndex是否存在于设备上
    my $index = $vtp->interfaces($ifindex);        # 获取接口信息

    unless ( exists $index->{$ifindex} ) {
        $vtp->error_throw("ifIndex $ifindex does not exist");    # 错误：接口不存在
        return;
    }

    # 检查VLAN是否存在于设备上
    my $vtp_vlans   = $vtp->v_state();    # 获取VTP VLAN状态
    my $vlan_exists = 0;

    foreach my $iid ( keys %$vtp_vlans ) {
        my $vlan    = 0;
        my $vtp_dom = 0;
        my $state   = $vtp_vlans->{$iid};    # 获取VLAN状态
        next unless defined $state;
        next if $state !~ /operational/;     # 跳过非操作状态
        if ( $iid =~ /(\d+)\.(\d+)/ ) {
            $vtp_dom = $1;                   # 管理域
            $vlan    = $2;                   # VLAN ID
        }

        $vlan_exists = 1 if ( $vlan_id eq $vlan );    # 检查VLAN是否存在
    }
    unless ($vlan_exists) {
        $vtp->error_throw(
            "VLAN $vlan_id does not exist or is not operational")
            ;                                         # 错误：VLAN不存在或非操作状态
        return;
    }

    return 1;                                         # 返回验证成功
}

1;
__END__

=head1 NAME

SNMP::Info::CiscoVTP - SNMP Interface to Cisco's VLAN Management MIBs

=head1 AUTHOR

Max Baker

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $vtp = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myswitch',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class = $vtp->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

SNMP::Info::CiscoVTP is a subclass of SNMP::Info that provides
information about a Cisco device's VLAN and VTP Domain membership.

Use or create in a subclass of SNMP::Info.  Do not use directly.

=head2 Inherited Classes

None.

=head2 Required MIBs

=over

=item F<CISCO-VTP-MIB>

=item F<CISCO-VLAN-MEMBERSHIP-MIB>

=item F<CISCO-VLAN-IFTABLE-RELATIONSHIP-MIB>

=back

=head1 GLOBALS

=over

=item $vtp->vtp_version()

(C<vtpVersion>)

=item $vtp->vtp_maxstore()

(C<vtpMaxVlanStorage>)

=item $vtp->vtp_notify()

(C<vtpNotificationsEnabled>)

=item $vtp->vtp_notify_create()

(C<vtpVlanCreatedNotifEnabled>)

=item $vtp->vtp_notify_delete()

(C<vtpVlanDeletedNotifEnabled>)

=item $vtp->vtp_trunk_set_serial()

(C<vlanTrunkPortSetSerialNo>)

=back

=head1 TABLE METHODS

Your device will only implement a subset of these methods.

=over

=item $vtp->i_vlan()

Returns a mapping between C<ifIndex> and assigned VLAN ID for access ports
and the default VLAN ID for trunk ports.

=item $vtp->i_untagged()

An alias for C<i_vlan>.

=item $vtp->i_vlan_membership()

Returns reference to hash of arrays: key = C<ifIndex>, value = array of VLAN
IDs.  These are the VLANs which are members of enabled VLAN list for the port.

  Example:
  my $interfaces = $vtp->interfaces();
  my $vlans      = $vtp->i_vlan_membership();

  foreach my $iid (sort keys %$interfaces) {
    my $port = $interfaces->{$iid};
    my $vlan = join(',', sort(@{$vlans->{$iid}}));
    print "Port: $port VLAN: $vlan\n";
  }

=item $vtp->i_subinterfaces()

Returns reference to hash of arrays: key = C<ifIndex>, value = array of
C<ifIndex>. These are the VLAN subinterfaces (C<l2vlan> type) for the parent
(C<ethernetCsmacd> type) interface.

  Example:
  my $interfaces = $vtp->interfaces();
  my $i_subs     = $vtp->i_subinterfaces();

  foreach my $iid (sort keys %$interfaces) {
    my $port = $interfaces->{$iid};
    my $subs = join(',', sort(map {$interfaces->{$_}} @{$i_subs->{$iid}}));
    print "Port: $port has subinterfaces: $subs\n";
  }

=item $vtp->i_vlan_membership_untagged()

Returns reference to hash of arrays: key = C<ifIndex>, value = array of VLAN
IDs.  These are the VLANs which are members of the untagged egress list for
the port.

=back

=head2 VLAN Table (C<CISCO-VTP-MIB::vtpVlanTable>)

See L<ftp://ftp.cisco.com/pub/mibs/supportlists/wsc5000/wsc5000-communityIndexing.html>
for a good treaty of how to connect to the VLANs

=over

=item $vtp->v_index()

(C<vtpVlanIndex>)

=item $vtp->v_state()

(C<vtpVlanState>)

=item $vtp->v_type()

(C<vtpVlanType>)

=item $vtp->v_name()

(C<vtpVlanName>)

=item $vtp->v_mtu()

(C<vtpVlanMtu>)

=item $vtp->v_said()

(C<vtpVlanDot10Said>)

=item $vtp->v_ring()

(C<vtpVlanRingNumber>)

=item $vtp->v_bridge()

(C<vtpVlanBridgeNumber>)

=item $vtp->v_stp()

(C<vtpVlanStpType>)

=item $vtp->v_parent()

(C<vtpVlanParentVlan>)

=item $vtp->v_trans1()

(C<vtpVlanTranslationalVlan1>)

=item $vtp->v_trans2()

(C<vtpVlanTranslationalVlan2>)

=item $vtp->v_btype()

(C<vtpVlanBridgeType>)

=item $vtp->v_hop_are()

(C<vtpVlanAreHopCount>)

=item $vtp->v_hop_ste()

(C<vtpVlanSteHopCount>)

=item $vtp->v_crf()

(C<vtpVlanIsCRFBackup>)

=item $vtp->v_type_ext()

(C<vtpVlanTypeExt>)

=item $vtp->v_if()

(C<vtpVlanIfIndex>)

=back

=head2 VLAN Membership Table (C<CISCO-VLAN-MEMBERSHIP-MIB::vmMembershipTable>)

=over

=item $vtp->i_vlan_type()

Static, Dynamic, or multiVlan.

(C<vmVlanType>)

=item $vtp->i_vlan2()

The VLAN that an access port is assigned to.

(C<vmVlan>)

=item $vtp->i_vlan_stat()

Inactive, active, shutdown.

(C<vmPortStatus>)

=item $vtp->i_vlan_1()

Each bit represents a VLAN.  This is 0 through 1023

(C<vmVlans>)

=item $vtp->i_vlan_2()

Each bit represents a VLAN.  This is 1024 through 2047

(C<vmVlans2k>)

=item $vtp->i_vlan_3()

Each bit represents a VLAN.  This is 2048 through 3071

(C<vmVlans3k>)

=item $vtp->i_vlan_4()

Each bit represents a VLAN.  This is 3072 through 4095

(C<vmVlans4k>)

=back

=head2 VLAN Membership Voice VLAN Table
(C<CISCO-VLAN-MEMBERSHIP-MIB::vmVoiceVlanTable>)

=over

=item $vtp->i_voice_vlan()

(C<vmVoiceVlanId>)

=back

=head2 Management Domain Table (C<CISCO-VTP-MIB::managementDomainTable>)

=over

=item $vtp->vtp_d_name()

(C<managementDomainName>)

=item $vtp->vtp_d_mode()

(C<managementDomainLocalMode>)

=item $vtp->vtp_d_rev()

(C<managementDomainConfigRevNumber>)

=item $vtp->vtp_d_updater()

(C<managementDomainLastUpdater>)

=item $vtp->vtp_d_last()

(C<managementDomainLastChange>)

=item $vtp->vtp_d_status()

(C<managementDomainRowStatus>)

=item $vtp->vtp_d_tftp()

(C<managementDomainTftpServer>)

=item $vtp->vtp_d_tftp_path()

(C<managementDomainTftpPathname>)

=item $vtp->vtp_d_pruning()

(C<managementDomainPruningState>)

=item $vtp->vtp_d_ver()

(C<managementDomainVersionInUse>)

=back

=head2 VLAN Trunk Port Table (C<CISCO-VTP-MIB::vlanTrunkPortTable>)

=over

=item $vtp->vtp_trunk_mgmt_dom()

(C<vlanTrunkPortManagementDomain>)

=item $vtp->vtp_trunk_encaps_t()

(C<vlanTrunkPortEncapsulationType>)

=item $vtp->vtp_trunk_vlans()

(C<vlanTrunkPortVlansEnabled>)

=item $vtp->vtp_trunk_vlans_2k()

(C<vlanTrunkPortVlansEnabled2k>)

=item $vtp->vtp_trunk_vlans_3k()

(C<vlanTrunkPortVlansEnabled3k>)

=item $vtp->vtp_trunk_vlans_4k()

(C<vlanTrunkPortVlansEnabled4k>)

=item $vtp->vtp_trunk_native()

(C<vlanTrunkPortNativeVlan>)

=item $vtp->i_pvid()

(C<vlanTrunkPortNativeVlan>)

=item $vtp->vtp_trunk_rstat()

(C<vlanTrunkPortRowStatus>)

=item $vtp->vtp_trunk_dyn()

(C<vlanTrunkPortDynamicState>)

=item $vtp->vtp_trunk_dyn_stat()

(C<vlanTrunkPortDynamicStatus>)

=item $vtp->vtp_trunk_vtp()

(C<vlanTrunkPortVtpEnabled>)

=item $vtp->vtp_trunk_encaps()

(C<vlanTrunkPortEncapsulationOperType>)

=back

=head1 SET METHODS

These are methods that provide SNMP set functionality for overridden methods
or provide a simpler interface to complex set operations.  See
L<SNMP::Info/"SETTING DATA VIA SNMP"> for general information on set
operations.

=over

=item $vtp->set_i_vlan ( vlan, ifIndex )

Changes an access (untagged) port VLAN, must be supplied with the numeric
VLAN ID and port C<ifIndex>.  This method should only be used on end station
(non-trunk) ports.

  Example:
  my %if_map = reverse %{$vtp->interfaces()};
  $vtp->set_i_vlan('2', $if_map{'FastEthernet0/1'})
    or die "Couldn't change port VLAN. ",$vtp->error(1);

=item $vtp->set_i_pvid ( pvid, ifIndex )

Sets port default VLAN, must be supplied with the numeric VLAN ID and
port C<ifIndex>.  This method should only be used on trunk ports.

  Example:
  my %if_map = reverse %{$vtp->interfaces()};
  $vtp->set_i_pvid('2', $if_map{'FastEthernet0/1'})
    or die "Couldn't change port default VLAN. ",$vtp->error(1);

=item $vtp->set_i_untagged ( vlan, ifIndex )

This method attempts to work out whether the port referenced by ifIndex is
trunking, and if so will return the value of C<set_i_pvid>. Otherwise, the
value of C<set_i_vlan> is returned.

=item $vtp->set_add_i_vlan_tagged ( vlan, ifIndex )

Adds the VLAN to the enabled VLANs list of the port, must be supplied with the
numeric VLAN ID and port C<ifIndex>.

  Example:
  my %if_map = reverse %{$vtp->interfaces()};
  $vtp->set_add_i_vlan_tagged('2', $if_map{'FastEthernet0/1'})
    or die "Couldn't add port to egress list. ",$vtp->error(1);

=item $vtp->set_remove_i_vlan_tagged ( vlan, ifIndex )

Removes the VLAN from the enabled VLANs list of the port, must be supplied
with the numeric VLAN ID and port C<ifIndex>.

  Example:
  my %if_map = reverse %{$vtp->interfaces()};
  $vtp->set_remove_i_vlan_tagged('2', $if_map{'FastEthernet0/1'})
    or die "Couldn't add port to egress list. ",$vtp->error(1);

=back

=cut
