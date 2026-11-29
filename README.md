# End-of-Term-Homework
This is a JavaEE end of term homework.

# GradeFlow 部署文档（DEPLOY.md）

本文件面向“没有参与开发的人”，按步骤可以在另一台 Windows 电脑上复现部署。
本项目是 JavaEE8 兼容版，使用 javax.servlet.*、Tomcat9、JDK8、Maven、MySQL8。

## 1. 环境前提

- JDK 8（JAVA_HOME 指向 JDK8）
- Apache Maven 3.9+
- Apache Tomcat 9.0.x
- MySQL 8.0.x
- 操作系统：Windows 10/11
- 项目目录：GradeFlow-JavaEE8

## 2. 初始化数据库

1. 启动 MySQL80 服务。
2. 进入项目的 database 目录，执行：

    mysql --default-character-set=utf8mb4 -u root -p < gradeflow_init.sql

3. 验证：

    mysql -u gradeflow_local_app -p -e "USE gradeflow_db; SHOW TABLES;"

应看到 7 张以 gf_ 开头的表。

## 3. 配置数据库连接

默认值在 src/main/java/com/gradeflow/store/Database.java：
- URL：jdbc:mysql://127.0.0.1:3306/gradeflow_db
- 用户：gradeflow_local_app

推荐用环境变量覆盖，不修改源码：

    set GRADEFLOW_DB_URL=jdbc:mysql://127.0.0.1:3306/gradeflow_db?useUnicode=true&characterEncoding=UTF-8&serverTimezone=Asia/Shanghai&useSSL=false&allowPublicKeyRetrieval=true
    set GRADEFLOW_DB_USER=gradeflow_local_app
    set GRADEFLOW_DB_PASSWORD=你的密码

## 4. 构建

    set JAVA_HOME=C:\Program Files\Java\java-1.8.0\jdk1.8.0_481
    mvn -o clean package

生成 target/gradeflow.war。

## 5. 部署到 Tomcat9

1. 准备独立 CATALINA_BASE（可选，推荐）：

    set CATALINA_HOME=D:\apache-tomcat-9.0.122
    set CATALINA_BASE=D:\AI\DeepSeek Harness\dsh-workspace\runtime\tomcat9-gradeflow
    set JAVA_HOME=C:\Program Files\Java\java-1.8.0\jdk1.8.0_481

2. 复制 WAR：

    copy target\gradeflow.war %CATALINA_BASE%\webapps\gradeflow.war

3. 启动：

    %CATALINA_HOME%\bin\startup.bat

4. 访问：

    http://localhost:8080/gradeflow/

5. 账号：teacher / 123456，或 20250101 / 123456。

## 6. 验证

- 登录教师账号，打开成绩录入，修改一个分数并保存。
- 打开班级分析，确认平均分和最近动态变化。
- 访问 /gradeflow/health，确认 database 为 UP。
- 重启 Tomcat 后再次登录，确认数据仍然存在。

## 7. 局域网访问

Tomcat Connector 不写 address 时默认绑定 0.0.0.0。用 ipconfig 查看本机 WLAN IPv4，
另一台设备访问：

    http://本机IPv4:8080/gradeflow/

需要 Windows 防火墙放行 TCP 8080，且 Wi-Fi 未开启 AP 隔离。

## 8. 常见问题

1. 8005 端口被占用：修改 CATALINA_BASE/conf/server.xml 的 Server port 为 8006。
2. 8080 端口被占用：修改 Connector port。
3. 数据库连接失败：确认 MySQL80 已启动、账号密码正确、端口 3306 可连接。
4. 表不存在：重新执行 database/gradeflow_init.sql。
5. 中文乱码：数据库、表、JDBC URL 统一 utf8mb4/UTF-8。
6. 启动报 javax.servlet 找不到：确认使用 Tomcat9，不是 Tomcat10。

## 9. 组件清单

- pom.xml
- src/main/java（31 个 Java 源文件）
- src/main/webapp（JSP、CSS、JS、web.xml）
- database/gradeflow_init.sql
- 本文件 DEPLOY.md
