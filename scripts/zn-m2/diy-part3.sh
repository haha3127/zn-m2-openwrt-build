#!/bin/bash
#
# Copyright (c) 2019-2020 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#
# https://github.com/P3TERX/Actions-OpenWrt
# File name: diy-part3.sh
# Description: OpenWrt DIY script part 3 (After Install feeds)
#

# Modify default IP
sed -i 's/192.168.1.1/192.168.11.1/g' package/base-files/files/bin/config_generate

#修改版本信息
sed -i "s/DISTRIB_DESCRIPTION='*.*'/DISTRIB_DESCRIPTION='OpenWrt IPQ6000 ZN-M2 (build time: $(date +%Y%m%d))'/g"  package/base-files/files/etc/openwrt_release
# 替换golang版本为1.27
rm -rf feeds/packages/lang/golang
git clone https://github.com/sbwml/packages_lang_golang -b 27.x feeds/packages/lang/golang

# ttyd免登陆
sed -i -r 's#/bin/login#/bin/login -f root#g' feeds/packages/utils/ttyd/files/ttyd.config

# design修改proxy链接
sed -i -r "s#navbar_proxy = 'openclash'#navbar_proxy = 'passwall'#g" feeds/luci/themes/luci-theme-design/luasrc/view/themes/design/header.htm

# 修复 USB 网卡（如中兴 F50 识别为 eth4）无 stat.speed 时 autocore ethinfo 报错
ETHINFO="package/extra/autocore/files/generic/ethinfo"
if [ -f "$ETHINFO" ] && ! grep -q 'if stat\.speed then' "$ETHINFO"; then
cat <<'EOF' > "$ETHINFO"
#!/usr/bin/lua
-- Copyright (C) 2022 Tianling Shen <cnsztl@immortalwrt.org>

local util = require "luci.util"
local jsonc = require "luci.jsonc"

local eth_info = {}
local ifname, stat
for ifname, stat in pairs(util.ubus("network.device", "status")) do
	if ifname:match("^(eth%d+)$") == ifname then
		local status, speed, duplex

		status = stat.carrier and 1 or 0

		if stat.speed then
			if stat.speed:sub(1, 1) == "-" or stat.speed:find("65535") then
				speed = " - "
			else
				speed = stat.speed:sub(1, -2) .. "Mb/s"
			end

			if stat.carrier and stat.speed:sub(-1) == "F" then
				duplex = 1
			else
				duplex = 0
			end
		else
			speed = " - "
			duplex = 0
		end

		eth_info[#eth_info+1] = { name = ifname, status = status,
					speed = speed, duplex = duplex }
	end
end

table.sort(eth_info,
	function(a, b)
		return a.name < b.name
	end)

print(jsonc.stringify(eth_info))
EOF
chmod +x "$ETHINFO"
fi

