#!/bin/bash

USERID=$(id -u)
LOGS_FOLDER="/var/log/shell-roboshop"
LOGS_FILE="$LOGS_FOLDER/$0.log"
R="\e[31m"
G="\e[32m"
Y="\e[33m"
N="\e[0m"
SCRIPT_DIR=$PWD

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

dnf list installed nodejs &>>$LOGS_FILE
if [ $? -eq 0 ]; then
    echo -e "$Y NodeJS is already installed.....SKIPPING $N" | tee -a $LOGS_FILE
else 
    dnf module list nodejs &>>$LOGS_FILE
    VALIDATE $? "Checking NodeJS module"

    dnf module disable nodejs -y &>>$LOGS_FILE
    VALIDATE $? "Disabling NodeJS module"

    dnf module enable nodejs:20 -y &>>$LOGS_FILE
    VALIDATE $? "Enabling NodeJS 20 version module"

    dnf install nodejs -y &>>$LOGS_FILE
    VALIDATE $? "Installing NodeJS"
fi

id roboshop &>>$LOGS_FILE
if [ $? -ne 0 ]; then
    useradd --system --home /app --shell /sbin/nologin --comment "roboshop system user" roboshop
    VALIDATE $? "Adding roboshop user"
else
    echo -e "$Y roboshop user already exists.....SKIPPING $N" | tee -a $LOGS_FILE
fi 

mkdir -p /app
VALIDATE $? "Creating /app directory"

curl -L -o /tmp/user.zip https://roboshop-artifacts.s3.amazonaws.com/user-v3.zip
VALIDATE $? "Downloading user code"

cd /app
VALIDATE $? "Changing directory to /app"

rm -rf /app/* &>>$LOGS_FILE
VALIDATE $? "Cleaning /app directory"

unzip /tmp/user.zip &>>$LOGS_FILE
VALIDATE $? "Extracting user code"

cd /app
npm install &>>$LOGS_FILE
VALIDATE $? "Installing NodeJS dependencies"

cp $SCRIPT_DIR/user.service /etc/systemd/system/user.service
VALIDATE $? "Copying user.service file to /etc/systemd/system/"

systemctl daemon-reload
VALIDATE $? "Reloading systemd daemon"

systemctl enable user &>>$LOGS_FILE
VALIDATE $? "Enabling user service"

systemctl start user &>>$LOGS_FILE
VALIDATE $? "Starting user service"