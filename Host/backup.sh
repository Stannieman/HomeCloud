#!/bin/sh
set -e

scriptPath=`dirname $(realpath $0)`
. $scriptPath/helpers.sh

CheckArgument() {
	HasArgument=0
	for argument in $Arguments; do
		if [ $argument = $1 ]
		then
			HasArgument=1
			return
		fi
	done
}

WaitForZfsOperation() {
	echo "\n\nWAITING FOR $1 TO FINISH…"
	while [ $(zpool status storage | grep -c "$2") != 0 ]
	do
		echo "WAITING FOR $1 TO FINISH…"
		sleep 10
	done
}

VerifyZfsOperation() {
	#Wait because zpool status does not show correct status immediately after the operation is done.
	sleep 5
	if [ $(zpool status storage | grep -c "$2") = 0 ]
	then
		echo "\n\nERROR: ZFS $1 DID NOT COMPLETE WITHOUT ERRORS!"
		exit
	fi
	echo "\n\nZFS $1 WAS OK!"
}

Arguments=$@

CheckArgument -ns
if [ $HasArgument -eq 0 ]
then
	CheckZfsSnapshots
	if [ $Error ]
	then
		echo "\n\nERROR: ZFS SNAPSHOTS ARE NOT OK!"
		exit
	fi
	echo "\n\nZFS SNAPSHOTS ARE OK!"
fi

echo "\n\nOPENING ENCRYPTED BACKUP DRIVE…"
cryptsetup --type luks2 --allow-discards open /dev/sdb encryptedsdb

echo "\n\nATTACHING BACKUP DRIVE TO ZFS POOL…"
zpool online storage encryptedsdb

WaitForZfsOperation RESILVER "scan: resilver in progress since "
VerifyZfsOperation RESILVER "scan: resilvered .* in .* with 0 errors on "

CheckArgument -t
if [ $HasArgument -eq 1 ]
then
	echo "\n\nDETACHING BACKUP DRIVE FROM ZFS POOL…"
	zpool offline storage encryptedsdb

	echo "\n\nTRIMMING DRIVES…"
	zpool trim storage encryptedsda
	WaitForZfsOperation TRIM "(trimming)"

	echo "\n\nATTACHING BACKUP DRIVE TO ZFS POOL…"
	zpool online storage encryptedsdb

	WaitForZfsOperation RESILVER "scan: resilver in progress since "
	VerifyZfsOperation RESILVER "scan: resilvered .* in .* with 0 errors on "
fi

CheckArgument -s
if [ $HasArgument -eq 1 ]
then
	echo "\n\nSCRUBBING ZFS POOL…"
	zpool scrub storage
	WaitForZfsOperation SCRUB "scan: scrub in progress since "
	VerifyZfsOperation SCRUB "scan: scrub repaired 0B in .* with 0 errors on "
fi

echo "\n\nDETACHING BACKUP DRIVE FROM ZFS POOL…"
zpool offline storage encryptedsdb

echo "\n\nCLOSING ENCRYPTED BACKUP DRIVE…"
cryptsetup close encryptedsdb

echo "\n\nPOWERING OFF DRIVE…"
echo 1 | tee /sys/block/sdb/device/delete

echo "\n\nBACKUP SUCCESSFULLY COMPLETED!"
