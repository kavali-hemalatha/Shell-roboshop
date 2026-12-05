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

cp $SCRIPT_DIR/rabbitmq.repo /etc/yum.repos.d/rabbitmq.repo &>>$LOGS_FILE
VALIDATE $? "Adding RabbitMQ repo"

dnf list installed rabbitmq-server &>>$LOGS_FILE
if [ $? -eq 0 ]; then
    echo -e "$Y RabbitMQ is already installed.....SKIPPING $N" | tee -a $LOGS_FILE
else
    dnf install rabbitmq-server -y &>>$LOGS_FILE
    VALIDATE $? "Installing RabbitMQ"
fi

systemctl enable rabbitmq-server &>>$LOGS_FILE
VALIDATE $? "Enabling RabbitMQ service"

systemctl start rabbitmq-server &>>$LOGS_FILE
VALIDATE $? "Starting RabbitMQ service"

echo "creating RabbitMQ user and granting permissions"

rabbitmqctl add_user roboshop roboshop123
rabbitmqctl set_permissions -p / roboshop ".*" ".*" ".*"
VALIDATE $? "Created RabbitMQ user and granted permissions"