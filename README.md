# GradeFlow · 班级成绩管理系统

一个使用 **Java EE（Jakarta Servlet 6 / JSP 3.1）** 构建的班级成绩管理网站，运行于 **Tomcat 10.1**，成绩和学生数据持久化到 **MySQL 8**。
项目采用原生 IntelliJ IDEA Web 工程结构，不使用 Maven / Gradle，也没有任何前端框架、CDN 或外部字体。

> 设计方向：扁平化 UI、靛蓝 + 薄荷绿配色、响应式布局、克制动画。
> 所有前端资源均在项目内，断网也能显示。

---

## 1. 功能一览

### 教师端
- **成绩录入**：整班 12 名学生 × 6 个科目，一张表编辑并一次保存；实时计算总分、均分、及格科目数。
- **学生管理**：新增、搜索、编辑、删除学生；学号即登录账号，自动创建学生账号。
- **成绩详情**：单名学生完整成绩、各科班级均分对比、总分、排名与账号信息。
- **密码重置**：把学生密码重置为默认密码 `123456`。
- **班级分析**：班级平均分、总体及格率、优秀率、学科横向对比、分数段分布、完整班级排名。
- **导出 CSV**：导出全班成绩单，带 UTF-8 BOM，Excel 可直接打开中文。
- **最近动态**：记录学生管理、成绩保存、密码重置和导出操作，并写入 MySQL。

### 学生端
- **个人概览**：个人平均分、及格率、班级排名，以及与班级平均分的差值。
- **我的成绩单**：分科成绩、班级均分差值、优势科目 / 优先提升科目与规则化学习建议。
- **班级参照**：在不暴露其他同学个人数据的情况下查看班级总体数据。
- **导出个人成绩单**：只导出本人数据。
- **修改密码**。

### 通用
- 教师 / 学生双角色登录、会话超时、角色访问控制。
- PBKDF2-HMAC-SHA256 密码散列。
- 表单服务端校验、友好错误提示。
- 桌面、平板、手机响应式布局。
- 浏览器原生密码显示按钮已隐藏，只保留自定义密码显隐按钮。
- 环形及格率图采用“彩色进度环从顶部顺时针生长到实际比例”的加载动画，整张图不旋转。
- 登录失败提示、退出登录、404 / 500 错误页。

---

## 2. 演示账号

| 角色 | 账号 | 密码 | 说明 |
| --- | --- | --- | --- |
| 教师 | `teacher` | `123456` | 可访问全部教师功能 |
| 学生 | `20250101` | `123456` | 陈星野，示例学生 |
| 学生 | `20250102` ~ `20250112` | `123456` | 其余 11 名种子学生 |

登录页提供“教师演示 / 学生演示”快捷填入按钮。

---

## 3. 技术栈与运行环境

| 项 | 值 |
| --- | --- |
| 语言级别 | Java 17 |
| Web 容器 | Tomcat 10.1.55 |
| Servlet API | Jakarta Servlet 6.0 |
| 视图 | JSP 3.1 + JSP Scriptlet（无 JSTL） |
| 数据库 | MySQL 8.0.46（本机） |
| 数据访问 | 原生 JDBC + PreparedStatement + MySQL Connector/J 8.0.33 |
| 前端 | 原生 HTML5 / CSS3 / JavaScript |
| 构建 | IntelliJ IDEA 原生构建，无 Maven / Gradle |

本机实际路径：
- IntelliJ IDEA：`D:\IntelliJ IDEA 2025.1`
- JDK：`C:\Program Files\Java\jdk-24`（IDEA 全局已注册名称 `24`）
- Tomcat：`D:\apache-tomcat-10.1.55`
- MySQL：`D:\MySQL\MySQL Server 8.0`（Windows 服务 MySQL80）
- JDBC 驱动：`src/main/webapp/WEB-INF/lib/mysql-connector-j-8.0.33.jar`

> 项目使用 JDK 24 运行、Java 17 语言级别，Tomcat 10.1.55 已实际验证。
> 如果换 JDK，只需在 IDEA 的 Project Structure 中换成 JDK 17+，语言级别保持 17。

---

## 4. 数据库设计

### 隔离方式
本项目使用**独立数据库 + 独立账号 + 统一表前缀**，与其他项目隔离：

- 数据库：`gradeflow_db`
- 专用账号：`gradeflow_local_app`
  - 只拥有 `gradeflow_db` 的 `SELECT / INSERT / UPDATE / DELETE` 权限
  - 不使用 root 账号连接应用
- 所有表统一使用 `gf_` 前缀
- 不修改、不删除其他数据库，例如 `exam_system`、`teaching_manage`

### 表结构

| 表 | 作用 | 关键约束 |
| --- | --- | --- |
| `gf_classes` | 班级信息 | 学校 + 班级名唯一 |
| `gf_exams` | 考试 / 学期 | 关联班级；`is_current` 标记当前考试 |
| `gf_subjects` | 科目 | `code` 唯一；`sort_order` 控制展示顺序 |
| `gf_students` | 学生 | `student_no` 唯一；关联班级；性别、状态 CHECK |
| `gf_users` | 教师 / 学生账号 | `username` 唯一；学生账号 `student_id` 唯一；角色 CHECK |
| `gf_scores` | 成绩 | 唯一键 `(exam_id, student_id, subject_id)`；0–100 CHECK |
| `gf_activity_logs` | 操作日志 | 独立记录，不因用户删除而丢失 |

数据库脚本：[database/gradeflow_init.sql](database/gradeflow_init.sql)

### 持久化机制
- 应用启动时从 MySQL 加载当前班级、当前考试、科目、学生、账号、成绩和最近日志到内存快照。
- 所有新增、修改、删除、成绩保存、密码修改、密码重置和日志都会同步写入 MySQL。
- 重启 Tomcat 后从 MySQL 重新加载，数据不会丢失。
- 页面读取和统计在内存快照上完成，响应较快。
- 当前定位为单机单实例教学应用；若需要多 Tomcat 实例同时写同一个库，应改为连接池 + 直接数据库查询或分布式一致性方案。

### 数据库初始化
本机已执行初始化。若数据库丢失，重新执行：

```bat
cd /d "D:\AI\DeepSeek Harness\dsh-workspace\GradeFlow\database"
"D:\MySQL\MySQL Server 8.0\bin\mysql.exe" --default-character-set=utf8mb4 -u root -p < gradeflow_init.sql
```

脚本会创建 `gradeflow_db`、`gf_` 表、演示数据、专用账号，并授予最小必要权限。

### 连接配置
默认配置位于 [Database.java](src/main/java/com/gradeflow/store/Database.java)，也可通过环境变量覆盖：

```text
GRADEFLOW_DB_URL
GRADEFLOW_DB_USER
GRADEFLOW_DB_PASSWORD
```

本地默认值：
- URL：`jdbc:mysql://127.0.0.1:3306/gradeflow_db?...`
- 用户：`gradeflow_local_app`
- 密码：`GradeFlow2026App`

> 生产部署请更换数据库密码，并使用环境变量，不要把正式密码提交到代码仓库。

---

## 5. 在 IDEA 中运行

1. 确认本机 MySQL80 服务已启动。
2. 打开 IDEA，选择 **File → Open**，打开：

   ```text
   D:\AI\DeepSeek Harness\dsh-workspace\GradeFlow
   ```

3. 如提示 Trust Project，选择信任，等待索引完成。
4. 右上角选择运行配置 **`Tomcat 10.1.55 · GradeFlow`**。
5. 点击 **Run**。
6. 浏览器访问：

   ```text
   http://localhost:8080/gradeflow/
   ```

7. 使用 `teacher / 123456` 或 `20250101 / 123456` 登录。

如果数据库没有启动或初始化，应用会启动失败，Tomcat 日志会提示 MySQL 连接或初始化问题。
部署到另一台电脑的完整步骤见：[部署到其他电脑.txt](部署到其他电脑.txt)。

---

## 6. 项目结构

```text
GradeFlow/
├── .idea/                                # IDEA 项目配置
│   ├── artifacts/
│   │   └── GradeFlow_war_exploded.xml    # 展开式 WAR 工件
│   ├── libraries/
│   │   └── Tomcat_10_1_55_Provided.xml   # 编译期 Tomcat API（provided）
│   ├── runConfigurations/
│   │   └── Tomcat_10_1_55.xml            # Tomcat 10 本地运行配置
│   ├── compiler.xml
│   ├── encodings.xml
│   ├── misc.xml
│   └── modules.xml
├── database/
│   └── gradeflow_init.sql                # 建库、建表、种子数据、专用账号
├── src/main/java/com/gradeflow/
│   ├── model/                            # 学生、科目、用户、统计模型
│   ├── store/
│   │   ├── Database.java                 # MySQL 连接与环境变量配置
│   │   └── GradeStore.java               # 数据快照 + MySQL 持久化
│   ├── util/                             # 密码、CSV、Web 工具
│   └── web/                              # Servlet / Filter / Listener
├── src/main/webapp/
│   ├── WEB-INF/
│   │   ├── lib/mysql-connector-j-8.0.33.jar
│   │   ├── views/                        # JSP 页面与 fragments
│   │   └── web.xml
│   ├── assets/
│   │   ├── css/app.css
│   │   └── js/app.js
│   ├── index.jsp
│   └── favicon.svg
├── GradeFlow.iml
├── README.md
├── 部署到其他电脑.txt
└── .gitignore
```

### 页面路由

| URL | 权限 | 功能 |
| --- | --- | --- |
| `/login` | 公开 | 登录 |
| `/dashboard` | 登录 | 教师工作台 / 学生概览 |
| `/scores` | 教师 | 全班成绩录入 |
| `/students` | 教师 | 学生名单、搜索 |
| `/students/form` | 教师 | 新增 / 编辑学生 |
| `/students/detail?id=` | 教师 | 学生成绩档案 |
| `/analysis` | 教师 | 班级分析、平均分、及格率、排名 |
| `/my-scores` | 学生 | 个人成绩单 |
| `/profile` | 登录 | 修改密码与账号信息 |
| `/export` | 登录 | 教师导出全班 CSV / 学生导出本人 CSV |
| `/logout` | 登录 | 退出 |

---

## 7. IDEA 与项目配置

项目级配置文件：

| 文件 | 作用 |
| --- | --- |
| `.idea/misc.xml` | 项目 SDK：JDK 24；语言级别 17 |
| `.idea/modules.xml` | 注册 `GradeFlow.iml` |
| `.idea/encodings.xml` | 全项目 UTF-8 |
| `.idea/compiler.xml` | Java 字节码目标 17 |
| `.idea/libraries/Tomcat_10_1_55_Provided.xml` | 编译期 Servlet/JSP API，provided |
| `.idea/artifacts/GradeFlow_war_exploded.xml` | 展开式 WAR 工件 |
| `.idea/runConfigurations/Tomcat_10_1_55.xml` | Tomcat 10.1.55 运行配置、`/gradeflow` 上下文、自动构建 artifact |
| `GradeFlow.iml` | Java 模块 + Web Facet |

本次 MySQL 接入相关新增/修改：
- `database/gradeflow_init.sql`：数据库初始化脚本。
- `src/main/java/com/gradeflow/store/Database.java`：MySQL 连接配置。
- `src/main/java/com/gradeflow/store/GradeStore.java`：从内存存储改为 MySQL 持久化数据源 + 启动快照。
- `src/main/webapp/WEB-INF/lib/mysql-connector-j-8.0.33.jar`：本地已有驱动，未下载。
- `src/main/java/com/gradeflow/web/AppContextListener.java`：启动时初始化数据库并输出持久化信息。
- 页面提示文字与部署文档同步更新。

未修改的全局配置：
- IDEA 全局 Tomcat 配置仍是已有的 `Tomcat 10.1.55`。
- IDEA 全局 JDK 仍未新增，使用已注册的 `24`。
- 未向 `D:\apache-tomcat-10.1.55\webapps` 手工部署任何内容。

---

## 8. 验证记录

已在交付环境实际完成：

- 30 个 Java 源文件使用 Java 17 目标编译通过。
- MySQL 8.0.46 创建独立数据库、专用账号和 7 张 `gf_` 表。
- 初始数据：1 个班级、1 场考试、6 个科目、12 名学生、13 个账号、72 条成绩、2 条日志。
- `gradeflow_local_app` 只拥有本库的 SELECT / INSERT / UPDATE / DELETE 权限。
- 通过 MySQL 持久化版 `GradeStore` 加载班级、科目、学生、账号、成绩和日志成功。
- 教师 / 学生密码校验成功。
- 班级平均分 78.7、及格率 88.9%、72 条成绩记录与预期一致。
- Tomcat 10.1.55 + JDK 24 实际部署页面验证。
- 新增测试学生 → 保存测试成绩 → 重启 Tomcat → 学生与成绩仍然存在 → 删除测试学生，
  验证了 MySQL 持久化、级联删除和重启重新加载。
- 登录页密码聚焦/输入状态下只显示一个自定义密码显隐按钮。
- 环形及格率图的加载动画让彩色进度弧从顶部按顺时针从 0% 生长到实际及格率，
  约 1.15 秒完成；内部柱子和整图旋转均已移除。
- 验证结束后已恢复演示数据库到 12 名学生、72 条成绩、2 条初始日志，并清理临时部署目录。
- 应用数据库账号无权限读取 `exam_system`，其他项目数据库保持原样。

---

## 9. 安全说明

- 密码使用 PBKDF2-HMAC-SHA256 散列保存。
- 管理操作全部经过服务端角色校验。
- 数据库使用独立最小权限账号。
- CSV 导出已做公式注入防护。
- 演示账号密码公开，仅用于课程演示；真实部署前应修改默认密码。
- 目前未加入 CSRF Token、登录限流和 HTTPS 反代配置。

---

## 10. 常见问题

**Q：为什么需要 MySQL？**
A：学生、账号、成绩和日志需要持久化，不能再用 JVM 内存作为唯一数据源。

**Q：MySQL 没启动会发生什么？**
A：应用启动初始化失败，Tomcat 部署不成功；日志会提示数据库连接问题。先启动 MySQL80 再运行。

**Q：只拷贝 WAR 到新电脑可以吗？**
A：不够。目标电脑还需要 JDK 17+、Tomcat 10.x 和可访问的 MySQL，并且要创建 `gradeflow_db`、初始化表结构。详细步骤见 [部署到其他电脑.txt](部署到其他电脑.txt)。

**Q：数据库表会不会和其他项目混在一起？**
A：不会。使用独立库 `gradeflow_db`、独立账号 `gradeflow_local_app`，所有表带 `gf_` 前缀，不操作其他库。

**Q：8080 被占用怎么办？**
A：修改 Tomcat 的 HTTP Connector 端口，访问新端口即可；项目没有写死端口。

**Q：重启 Tomcat 数据会丢失吗？**
A：不会。数据在 MySQL 中，重启后会重新加载。

**Q：多个 Tomcat 同时访问同一个库会怎样？**
A：本项目使用启动时加载的内存快照。多个实例同时写库可能出现缓存不一致，建议单实例运行；多实例需要改为实时数据库查询。

**Q：为什么没有 Maven？**
A：项目使用 IDEA 原生 Web 构建，减少额外的构建依赖。数据库驱动作为项目运行库随 `WEB-INF/lib` 打包。

---

## 11. 交付说明

- 项目目录：`GradeFlow/`
- 未安装新的软件。
- 未下载任何依赖；MySQL Connector/J 来自本机已有的 Maven 本地仓库。
- 前端不依赖 CDN、外部字体或图片。
- 验证临时目录会全部清理，不在工作区留下截图或测试部署。
