#!/bin/bash

USERID=$(id -u)
LOGS_FOLDER="/var/log/shell-roboshop"
LOGS_FILE="$LOGS_FOLDER/$0.log"
R="\e[31m"
G="\e[32m"
Y="\e[33m"
N="\e[0m"
SCRIPT_DIR=$PWD
MYSQL_HOST=mysql.daws-hemalatha.online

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

dnf list installed maven &>>$LOGS_FILE
if [ $? -eq 0 ]; then
    echo -e "$Y Maven is already installed.....SKIPPING $N" | tee -a $LOGS_FILE
else
    dnf install maven -y &>>$LOGS_FILE 
    VALIDATE $? "Installing Maven"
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

curl -L -o /tmp/shipping.zip https://roboshop-artifacts.s3.amazonaws.com/shipping-v3.zip
VALIDATE $? "Downloading shipping code"

cd /app
VALIDATE $? "Changing directory to /app"

rm -rf /app/* &>>$LOGS_FILE
VALIDATE $? "Cleaning /app directory"

unzip /tmp/shipping.zip &>>$LOGS_FILE
VALIDATE $? "Extracting shipping code"

cd /app 
mvn clean package &>>$LOGS_FILE
VALIDATE $? "Building shipping code"

mv target/shipping-1.0.jar shipping.jar 
VALIDATE $? "Moving and renaming shipping jar file"

cp $SCRIPT_DIR/shipping.service /etc/systemd/system/shipping.service
VALIDATE $? "Copying shipping service file to /etc/systemd/system/"

systemctl daemon-reload
VALIDATE $? "Reloading systemd daemon"

systemctl enable shipping &>>$LOGS_FILE
VALIDATE $? "Enabling shipping service"

systemctl start shipping &>>$LOGS_FILE
VALIDATE $? "Starting shipping service"

echo "For loading shipping schema, installing mysql client and loading schema"

dnf list installed mysql &>>$LOGS_FILE
if [ $? -eq 0 ]; then
    echo -e "$Y MySQL client is already installed.....SKIPPING $N" | tee -a $LOGS_FILE
else
    dnf install mysql -y &>>$LOGS_FILE
    VALIDATE $? "Installing MySQL client"
fi

mysql -h $MYSQL_HOST -uroot -pRoboShop@1 -e 'use cities'
if [ $? -ne 0 ]; then

    mysql -h $MYSQL_HOST -uroot -pRoboShop@1 < /app/db/schema.sql &>>$LOGS_FILE
    mysql -h $MYSQL_HOST -uroot -pRoboShop@1 < /app/db/app-user.sql &>>$LOGS_FILE
    mysql -h $MYSQL_HOST -uroot -pRoboShop@1 < /app/db/master-data.sql &>>$LOGS_FILE
    VALIDATE $? "Loaded data into MySQL"
else
    echo -e "data is already loaded ... $Y SKIPPING $N" | tee -a $LOGS_FILE
fi

systemctl enable shipping &>>$LOGS_FILE
systemctl start shipping
VALIDATE $? "Enabled and started shipping"