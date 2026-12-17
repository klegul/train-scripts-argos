#!/bin/bash
nmcli connection show --active | grep "WIFIonICE" > /dev/null
if [ $? -eq 0 ]; then
  URL="https://iceportal.de/api1/rs/trip"

  output=$(curl -s $URL)

  if [ $(echo "$output" | wc -c) -gt 1 ]; then
    stop_index=$(echo "$output" | jq --raw-output ".actualNextStop // .actualCurrentStop")
    scheduled_time=$(echo "$output" | jq --raw-output ".stops[$stop_index].scheduledTime")
    actual_time=$(echo "$output" | jq --raw-output ".stops[$stop_index].actualTime")
    scheduled_sec=$(date -d "$scheduled_time" "+%s")
    actual_sec=$(date -d "$actual_time" "+%s")
    delay_min=$(( (actual_sec - scheduled_sec) / 60 ))
    if [ "$delay_min" -gt 0 ]; then
      delay="+$delay_min"
    elif [ "$delay_min" -lt 0 ]; then
      delay="$delay_min"
    else
      delay=""
    fi
    arrival=$(date -d "$scheduled_time" "+%H:%M")
    next_stop=$(echo "$output" | jq --raw-output ".stops[$stop_index].stationName")

    echo "$arrival $delay"
    echo "---"

    stops=()
    scheduled_times=()
    actual_times=()
    mapfile -t stops < <(echo "$output" | jq -r ".stops[$stop_index:][] | .stationName")
    mapfile -t scheduled_times < <(echo "$output" | jq --raw-output ".stops[$stop_index:][] | .scheduledTime")
    mapfile -t actual_times < <(echo "$output" | jq --raw-output ".stops[$stop_index:][] | .actualTime")

    COUNTER=0
    for stop in "${stops[@]}"; do
      stop_scheduled_sec=$(date -d "${scheduled_times[COUNTER]}" "+%s")
      stop_actual_sec=$(date -d "${actual_times[COUNTER]}" "+%s")
      stop_arrival=$(date -d "${scheduled_times[COUNTER]}" "+%H:%M")
      stop_delay_min=$(( (stop_actual_sec - stop_scheduled_sec) / 60 ))
      if [ "$stop_delay_min" -gt 0 ]; then
        stop_delay="+$stop_delay_min"
      elif [ "$stop_delay_min" -lt 0 ]; then
        stop_delay="$stop_delay_min"
      else
        stop_delay=""
      fi

      echo "$stop_arrival $stop_delay - $stop"
      let COUNTER++
    done
  else
    echo "---"
  fi
else
  echo "---"
fi
