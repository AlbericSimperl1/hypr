#!/usr/bin/env bash
# Dutch date for the lock screen ("Dinsdag 15 december"); no nl locale is generated on this system.

days=(Zondag Maandag Dinsdag Woensdag Donderdag Vrijdag Zaterdag)
months=(januari februari maart april mei juni juli augustus september oktober november december)
read -r wd d m < <(date '+%w %-d %-m')
echo "${days[wd]} $d ${months[m - 1]}"
