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

dnf list installed redis &>>$LOGS_FILE
if [ $? -eq 0 ]; then
    echo -e "$Y Redis is already installed.....SKIPPING $N" | tee -a $LOGS_FILE
else
    dnf module disable redis -y &>>$LOGS_FILE
    VALIDATE $? "Disabling Redis module"

    dnf module enable redis:7 -y &>>$LOGS_FILE
    VALIDATE $? "Enabling Redis 7 version module"

    dnf install redis -y &>>$LOGS_FILE
    VALIDATE $? "Installing Redis"
fi

sed -i -e 's/127.0.0.1/0.0.0.0/g' -e '/protected-mode/s/yes/no/' /etc/redis/redis.conf
VALIDATE $? "Updating Redis config .. Allowing remote connections and disabling protected mode"

systemctl enable redis &>>$LOGS_FILE
VALIDATE $? "Enabling Redis service"  

systemctl start redis &>>$LOGS_FILE
VALIDATE $? "Starting Redis service"