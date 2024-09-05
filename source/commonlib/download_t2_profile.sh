#!/usr/bin/env bash
##################################################################
## Script to download Telemetry 2.0 profiles from XConf in the
## absence of Webconfig
##
## Author: Bryce Young
##################################################################
source /etc/include.properties
source $RDK_PATH/utils.sh

RFC_GET="dmcli eRT retv"
RFC_SET="dmcli eRT setv"


DM_CONFIG_ENTRY="Device.DeviceInfo.X_RDKCENTRAL-COM_RFC.Feature.Telemetry.ConfigURL"
DM_PROFILE_ENTRY="Device.X_RDKCENTRAL-COM_T2.ReportProfiles"
XCONF_T2_PROFILE_API="getTelemetryProfiles"

# Constructs the URL for the T2 Profile API using Telelemetry.ConfigURL from the data model
#
# Return:
#   URL for the T2 Profile API
getXconfURL() {
    echo "$($RFC_GET $DM_CONFIG_ENTRY | rev | cut -d '/' -f 2- | rev)"
}

# Constructs the parameter string for T2 Profile API using functions sourced from /etc/waninfo.sh
#
# Return:
#   Parameter string for the T2 Profile API
getProfileParameters() {
    PARAMS='estbMacAddress='$(getErouterMacAddress)
    PARAMS+='&ecmMacAddress='$(getMacAddress)
    PARAMS+='&env='$(getBuildType)
    PARAMS+='&model='$(getModel)
    PARAMS+='&firmwareVersion='$(getFWVersion)
    PARAMS+='&version=2'
    echo "$PARAMS"
}

# Returns the HTTP status code for the specified URL
#
# Params:
#   $1  The URL to verify
#
# Returns:
#   The HTTP status code
#
getHttpStatusForURL() {
    echo "$(curl -I "$1" | head -n1 | awk '{print $2}')"
}

# Construct the URL to pull the T2 profile
T2_PROFILE_URL="$(getXconfURL)"

if [[ -n "$T2_PROFILE_URL" ]]; then
    T2_PROFILE_URL+="/$XCONF_T2_PROFILE_API?$(getProfileParameters)"
    
    if [[ "$(getHttpStatusForURL $T2_PROFILE_URL)" == "200" ]]; then
        # Download the profile and set it in the data model 
        JSON_BLOB="$(curl "$T2_PROFILE_URL")"
        $RFC_SET $DM_PROFILE_ENTRY string $JSON_BLOB
    else
        echo "Failed to download a Telemetry profile from $T2_PROFILE_URL"
    fi
else 
    echo "Telemetry.ConfigURL has not been set"
    echo "Set it with '$RFC_SET $DM_CONFIG_ENTRY string <value>'"
fi