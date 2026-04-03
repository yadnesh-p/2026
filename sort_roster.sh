#!/bin/bash

# Help fuction for script usage
help_function(){
	echo "Usage: $0 -n <no. of working days> -f <path to the roster file> -s <field separator>"
	echo "-f: provide relative path or absolute path to the roster file"
	echo "-n: No. of working days in that months"
	echo "-s: Delimiter used to differntiate columns, accepted delimiters are (':',';','~','|')"
	echo "eg. $0 -f /Users/yadneshp/new_roster -n 20 -s '|' "
	exit
}

#Arguments validity check
check_file(){
	if [ ! -f "${file}" ]; then
		echo "${file} does not exist"
		exit
	else
		T=$(grep -c "" ${file})
		if [ $T -eq 0 ]; then
			echo "${file} is empty"
			exit
		elif [[ $T -gt 0 && $T -le 31 ]] ; then
			#column=$(awk -F "$separator" '{print NF ; exit}' ${file})
			column=$(awk -F "$separator" 'NF!=7' ${file} | wc -l)
			echo "$column"
			if [ $column -gt 0 ]; then
				lines=$(awk -F "$separator" 'NF!=7 {printf "%s,", NR}' ${file} | sed -E 's/,$//g' )
				echo "Invalid file ${file} given please check"
				echo "It should contain only 7 columns separated by $separator"
				echo "current file $file contains less or more columns on line number $lines"
				exit
			fi
		else
			echo "Invalid file $file given no of lines are greater than expected"
			exit
		fi
	fi
}
				
	

check_separator(){
	if [ $separator = "|" ] || [ $separator = ":" ] || [ $separator = ";" ] || [ $separator = "~" ]; then
    		#echo "-f is ${file} and -n is $number and s is $separator"
		return 0
	else
		echo "Invalid Separator"
		help_function
	fi
}
check_number(){
	T=$(grep -c "" ${file})
	if [[ $number -gt 0 && $number -le $T ]]; then
		echo "-f is ${file} and -n is $number and s is $separator"
	else
		echo "-n should be a number from 1 till $T"
		exit
	fi
}

while getopts "n:f:s:" opt ; do
	case $opt in
		n) number="$OPTARG" ;;
		f) file="$OPTARG" ;;
		s) separator="$OPTARG";;
		*) help_function ;;
	 esac
done


if [ -z "${file}" ] || [ -z "$number" ] || [ -z "$separator" ]; then
	help_function
else
	check_separator
	check_file
	check_number
fi

# Main function which takes the input file to generate the output
main(){
awk -F"$separator" '{print $3,$4,$5,$6,$7}' ${file} | sed -E 's/ /,/g' > ${file}_master
cat << EOF > ${file}_index.html
<!DOCTYPE html>
<html lang="en"
<head>
	<meta charset="UTF-8"
	<meta name="viewport" content="width=device-width,initial=scale=1.0">
	<title>Roster Summary</title>
	<style>
		table {
			border-collapse: collapse;
			width: 100%;
		}
		th, td {
			border: 1px solid #ddd;
			padding: 8px;
			text-align: center;
		}
		th {
			background-color: #4CAF50;
			color: white;
		}
	</style>
</head>
<body>
	<table>
		<thead>
			<tr>
				<th>Name</th>		
				<th>Total Days</th>		
				<th>Alloted Days</th>		
				<th>Working Dates</th>		
				<th>Leave Dates</th>		
				<th>Morning Count</th>		
				<th>General Count</th>		
				<th>Mid Count</th>		
				<th>Afternoon Count</th>		
				<th>Night Count</th>		
			</tr>
		</thead>
		<tbody>
EOF
}

# Sort funtion to make the input file readable and executable to the script
sort_roster(){
	main 
	sed -iE 's/ //g' ${file}_master
	for i in $(cat ${file}_master) ; do echo $i | awk 'BEGIN{RS=","}{print $0 | "sort"}' | awk 'ORS=",";END{print"\b \n"}' ; done | grep -o "[A-Z].*"	
	}

sort_roster  > ${file}_sorted
#echo "Name~Total Days~Alloted Days~Working Dates~Leave Dates~Morning Count~General Count~Mid Count~Afternoon Count~Night Count"

echo "${file}_index.html is created, please open it with browser to view roster summary"
#final report function to get the output file "~" separated
final_report(){
	#echo "$member~$2~$occurrence_count~$working~$leaves~$morning~$general~$mid~$afternoon~$night"
	create_html_file 
}


create_html_file(){
cat << EOF >> ${file}_index.html
			<tr>
				<td>$member</td>
				<td>$number</td>
				<td>$occurrence_count</td>
				<td>$working</td>
				<td>$leaves</td>
				<td>$morning</td>
				<td>$general</td>
				<td>$mid</td>
				<td>$afternoon</td>
				<td>$night</td>
			</tr>
EOF
}


# Monthly report fuction to calculate working days,leaves of the member
get_month_report(){
	#echo -e "---\nMonthly report for $member\n---"
	#echo -e "Total Working days: $number"
	#echo "Alloted Working days: $occurrence_count"
	leaves=$(grep -von "$member" ${file}_sorted | cut -d":" -f1 | awk 'ORS=",";END{print"\b \n"}' | tr -d '\r\n\b' | sed -E 's/ //g' | sed -E 's/,*$//g') 
	working=$(grep -on "$member" ${file}_sorted | cut -d":" -f1 | awk 'ORS=",";END{print"\b \n"}' | tr -d '\r\n\b' | sed -E 's/ //g' | sed -E 's/,*$//g')
	morning=$(awk -F"$separator" '{print $3}' ${file} | grep -c $member)
	general=$(awk -F"$separator" '{print $4}' ${file} | grep -c $member)
	mid=$(awk -F"$separator" '{print $5}' ${file} | grep -c $member)
	afternoon=$(awk -F"$separator" '{print $6}' ${file} | grep -c $member)
	night=$(awk -F"$separator" '{print $7}' ${file} | grep -c $member)
	#echo "morning count for $member is: $morning"
	#echo "Leave dates: $leaves"
	#echo "Alloted working dates: $working"
	#echo -en "---\nEND for $member\n---\n"
	final_report
	}

# Duplicate entry function is used to check if resource is rostered more than once in a day
check_duplicate_entry(){
	members=("Achal" "Amar" "Barathi" "Digambar" "Hema" "Kishore" "Mayur" "Rameshwar" "Sumit" "Yadnesh")
	for member in ${members[@]}; do
	word_count=$(grep -o $member ${file}_sorted | wc -l)
	occurrence_count=$(grep -c "$member" ${file}_sorted)
	#echo -ne "\n---\nChecking for $member -->"
	if [ $word_count -eq $occurrence_count ]; then
	#echo "No duplicates found"
	get_month_report
	else
	dups=$(grep -on "$member" ${file}_sorted | uniq -d | cut -d":" -f1 | awk 'ORS=",";END{print"\b \n"}' | head -n1)
	#echo "$member has been rostered more than once on dates: $dups"
	#echo -en "---\nEND for $member\n---\n"
	fi
	done
cat << EOF >> ${file}_index.html
		</tbody>
	</table>
</body>
</html>
EOF
}
check_duplicate_entry

