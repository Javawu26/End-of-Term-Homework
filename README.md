# GradeFlow · 班级学生成绩管理系统（JavaEE8 兼容版）

本目录是 GradeFlow 的 JavaEE8 兼容副本，用于《JAVA EE及高级开发》课程实验四~八。
原项目 D:\IntelliJ IDEA 2025.1\IdeaProjects\GradeFlow 保持只读，未做任何修改。

## 技术栈

- JavaEE8（javax.servlet.*、javax.servlet.jsp.*）
- Servlet 4.0 运行时（Tomcat 9.0.122）
- JDK 8
- Maven 3.9.16，war 打包
- MySQL 8.0.46，JDBC PreparedStatement
- JSP + 原生 HTML/CSS/JavaScript

## 与原始项目的差异

- jakarta.servlet.* 改为 javax.servlet.*（80 处）
- web.xml 改为 JavaEE8 的 4.0 命名空间
- 新增 Maven pom.xml，war 打包
- record / Stream.toList / List.copyOf / List.of / Map.of / String.strip / isBlank 等改为 JDK8 可编译写法
- 新增 /health 健康检查端点
- 新增 DEPLOY.md，重写本 README
- 未修改任何页面视觉和业务功能

## 演示账号

- 教师：teacher / 123456
- 学生：20250101 / 123456

## 构建

设置 JAVA_HOME 为 JDK8，然后在本目录执行：

    mvn -o clean package

生成 target/gradeflow.war 和展开目录 target/gradeflow。

## 部署

推荐使用独立 CATALINA_BASE：

    set CATALINA_HOME=D:\apache-tomcat-9.0.122
    set CATALINA_BASE=D:\AI\DeepSeek Harness\dsh-workspace\runtime\tomcat9-gradeflow
    set JAVA_HOME=C:\Program Files\Java\java-1.8.0\jdk1.8.0_481
    copy target\gradeflow.war %CATALINA_BASE%\webapps\
    %CATALINA_HOME%\bin\startup.bat

访问 http://localhost:8080/gradeflow/。

数据库默认连接本机 MySQL80 的 gradeflow_db，账号 gradeflow_local_app。
可以通过 GRADEFLOW_DB_URL、GRADEFLOW_DB_USER、GRADEFLOW_DB_PASSWORD 覆盖。

## 健康检查

    http://localhost:8080/gradeflow/health

返回 status、database、databaseMessage、time，用于部署后快速验证数据库连接。

## 数据库初始化

本机已初始化。若数据库丢失，在 database 目录执行：

    mysql --default-character-set=utf8mb4 -u root -p < gradeflow_init.sql

脚本创建 gradeflow_db、7 张 gf_ 表、演示数据和最小权限账号。

## 常见问题

- 8080 被占用：修改 CATALINA_BASE/conf/server.xml 的 Connector 端口。
- 8005 被占用：修改 Server port 为 8006 或其他空闲端口。
- 启动报数据库连接失败：确认 MySQL80 已启动，gradeflow_local_app 密码正确。
- 页面 500 且提示 gf_ 表不存在：没有执行 database/gradeflow_init.sql。
- 中文乱码：JDBC URL 保持 characterEncoding=UTF-8，数据库使用 utf8mb4。

## 原项目

原始项目路径：D:\IntelliJ IDEA 2025.1\IdeaProjects\GradeFlow
本副本只用于课程报告和截图，不覆盖原项目。
