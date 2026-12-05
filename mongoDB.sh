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

cp mongo.repo /etc/yum.repos.d/mongo.repo &>>$LOGS_FILE
VALIDATE $? "Adding MongoDB repo"

dnf install mongodb-org -y &>>$LOGS_FILE
VALIDATE $? "Installing MongoDB"

systemctl enable mongod &>>$LOGS_FILE
VALIDATE $? "Enabling MongoDB" 

systemctl start mongod &>>$LOGS_FILE
VALIDATE $? "Starting MongoDB"

sed -i 's/127.0.0.1/0.0.0.0/g' /etc/mongod.conf
VALIDATE $? "Updating MongoDB config"

systemctl restart mongod &>>$LOGS_FILE
VALIDATE $? "Restarting MongoDB"