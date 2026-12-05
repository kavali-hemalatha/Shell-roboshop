#!/bin/bash

USERID=$(id -u)
LOGS_FOLDER="/var/log/shell-roboshop"
LOGS_FILE="$LOGS_FOLDER/$0.log"
R="\e[31m"
G="\e[32m"
Y="\e[33m"
N="\e[0m"

mkdir -p $LOGS_FOLDER

if [ $USERID -ne 0 ]; then
    echo -e "$R This script should be run as root user $N"
    exit 1
fi

VALIDATE(){
    if [ $1 -ne 0 ]; then
        echo -e "$2.........$R FAILURE $N" | tee -a $LOGS_FILE
        exit 1
    else
        echo -e "$2.........$G SUCCESS $N" | tee -a $LOGS_FILE
    fi
}

dnf list installed mysql-server &>>$LOGS_FILE
if [ $? -eq 0 ]; then
    echo -e "$Y MySQL is already installed.....SKIPPING $N" | tee -a $LOGS_FILE
else
    dnf install mysql-server -y &>>$LOGS_FILE
    VALIDATE $? "Installing MySQL"
fi

systemctl enable mysqld &>>$LOGS_FILE
VALIDATE $? "Enabling MySQL service"

systemctl start mysqld &>>$LOGS_FILE
VALIDATE $? "Starting MySQL service"

echo "changing the default root password"

read -s -p "Enter MySQL Root Password: " MYSQL_ROOT_PASSWORD
echo

mysql_secure_installation --set-root-pass "$MYSQL_ROOT_PASSWORD"
VALIDATE $? "Setting MySQL Root Password"
