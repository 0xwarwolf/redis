chmod +x redis-fix.sh
./redis-fix.sh 

./redis-fix.sh restore redis-rogue-server.py



mysql -h TARGET -u root -p        # try blank / weak creds
nmap -p3306 --script mysql-info,mysql-empty-password,mysql-enum TARGET
