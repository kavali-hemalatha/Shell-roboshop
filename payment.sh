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

dnf list installed python3 gcc python3-devel &>>$LOGS_FILE
if [ $? -eq 0 ]; then
    echo -e "$Y Python3, GCC and Python3-devel are already installed.....SKIPPING $N" | tee -a $LOGS_FILE
else
    dnf install python3 gcc python3-devel -y &>>$LOGS_FILE
    VALIDATE $? "Installing Python3, GCC and Python3-devel"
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

curl -L -o /tmp/payment.zip https://roboshop-artifacts.s3.amazonaws.com/payment-v3.zip
VALIDATE $? "Downloading payment application"

cd /app
VALIDATE $? "Changing directory to /app"

rm -rf /app/* &>>$LOGS_FILE
VALIDATE $? "Cleaning /app directory"  

unzip /tmp/payment.zip &>>$LOGS_FILE
VALIDATE $? "Extracting payment application"

cd /app 
pip3 install -r requirements.txt &>>$LOGS_FILE
VALIDATE $? "Installing Python dependencies"

cp $SCRIPT_DIR/payment.service /etc/systemd/system/payment.service
VALIDATE $? "Copying payment.service file to /etc/systemd/system/"

systemctl daemon-reload
VALIDATE $? "Reloading systemd daemon"

systemctl enable payment &>>$LOGS_FILE
VALIDATE $? "Enabling payment service"

systemctl start payment &>>$LOGS_FILE
VALIDATE $? "Starting payment service"