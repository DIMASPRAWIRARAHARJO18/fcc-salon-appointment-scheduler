#! /bin/bash

PSQL="psql -X --username=freecodecamp --dbname=salon --tuples-only --no-align -c"

printf "\n~~~~~ MY SALON ~~~~~\n\n"
printf "Welcome to My Salon, how can I help you?\n\n"

MAIN_MENU() {
  # Kalau ada pesan (mis. invalid service), tampilkan dulu
  if [[ -n "$1" ]]; then
    printf "%s\n" "$1"
  fi

  # Tampilkan daftar services
  SERVICES_LIST="$($PSQL "SELECT service_id, name FROM services ORDER BY service_id;")"
  echo "$SERVICES_LIST" | while IFS="|" read -r SERVICE_ID NAME
  do
    echo "${SERVICE_ID}) ${NAME}"
  done

  # Baca pilihan service
  read SERVICE_ID_SELECTED

  # Validasi input harus angka
  if [[ ! "$SERVICE_ID_SELECTED" =~ ^[0-9]+$ ]]; then
    MAIN_MENU "I could not find that service. What would you like today?"
    return
  fi

  # Ambil nama service dari DB
  SERVICE_NAME="$($PSQL "SELECT name FROM services WHERE service_id=$SERVICE_ID_SELECTED;")"
  SERVICE_NAME="$(echo "$SERVICE_NAME" | sed -E 's/^ *| *$//g')"

  # Kalau service tidak ada, ulang menu
  if [[ -z "$SERVICE_NAME" ]]; then
    MAIN_MENU "I could not find that service. What would you like today?"
    return
  fi

  # Phone
  printf "\nWhat's your phone number?\n"
  read CUSTOMER_PHONE

  # Cari customer
  CUSTOMER_ROW="$($PSQL "SELECT customer_id, name FROM customers WHERE phone='$CUSTOMER_PHONE';")"

  if [[ -z "$CUSTOMER_ROW" ]]; then
    printf "\nI don't have a record for that phone number, what's your name?\n"
    read CUSTOMER_NAME
    $PSQL "INSERT INTO customers(phone, name) VALUES('$CUSTOMER_PHONE', '$CUSTOMER_NAME');" >/dev/null

    CUSTOMER_ID="$($PSQL "SELECT customer_id FROM customers WHERE phone='$CUSTOMER_PHONE';")"
    CUSTOMER_ID="$(echo "$CUSTOMER_ID" | sed -E 's/^ *| *$//g')"
  else
    CUSTOMER_ID="$(echo "$CUSTOMER_ROW" | cut -d'|' -f1 | sed -E 's/^ *| *$//g')"
    CUSTOMER_NAME="$(echo "$CUSTOMER_ROW" | cut -d'|' -f2 | sed -E 's/^ *| *$//g')"
  fi

  # Time
  printf "\nWhat time would you like your %s, %s?\n" "$SERVICE_NAME" "$CUSTOMER_NAME"
  read SERVICE_TIME

  # Insert appointment
  $PSQL "INSERT INTO appointments(customer_id, service_id, time) VALUES($CUSTOMER_ID, $SERVICE_ID_SELECTED, '$SERVICE_TIME');" >/dev/null

  # Output sukses
  printf "\nI have put you down for a %s at %s, %s.\n" "$SERVICE_NAME" "$SERVICE_TIME" "$CUSTOMER_NAME"
}

MAIN_MENU
