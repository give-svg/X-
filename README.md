# crypto-alpha-radar

一个用于每 30 分钟监控 50 个英文区 X 账号的 Python 自动化系统。
它会抓取最新推文，过滤低价值内容，调用 OpenAI `gpt-5.4-mini` 分析，并把结构化结果推送到 Telegram。

## 功能

- 抓取指定账号最新推文
- 只保留最近 30 分钟内容
- 过滤转推、引用转发、meme、广告、项目推广、互动诱导、低信息量内容
- 调用 OpenAI 生成结构化 JSON
- SQLite 去重
- 日志系统
- 失败重试
- 异常不中断主循环
- 长期运行
- Render Cron Job 部署
- HIGH-CONVICTION SIGNAL 标记
- SENTIMENT REVERSAL 标记
- 统计高频 token / narrative

## 目录

```text
crypto_alpha/
    scraper.py
    analyzer.py
    publisher.py
    db.py
    scheduler.py
    config.py
requirements.txt
Dockerfile
render.yaml
.env.example
accounts.txt
README.md
main.py
scheduler.py
```

## 安装步骤

1. 安装 Python 3.11+
2. 创建虚拟环境

```bash
python -m venv .venv
.venv\Scripts\activate
```

3. 安装依赖

```bash
pip install -r requirements.txt
```

4. 复制环境变量文件

```bash
copy .env.example .env
```

5. 填写 `.env`

## 环境变量

必须配置：

- `OPENAI_API_KEY`
- `TELEGRAM_BOT_TOKEN`
- `TELEGRAM_CHAT_ID`

可选配置：

- `DATABASE_PATH`
- `ACCOUNTS_FILE`
- `LOG_DIR`
- `POLL_INTERVAL_MINUTES`
- `LOOKBACK_MINUTES`
- `OPENAI_MODEL`

## Telegram Bot 创建方法

1. 在 Telegram 搜索 `@BotFather`
2. 发送 `/newbot`
3. 按提示设置 bot 名称和用户名
4. 获取 `TELEGRAM_BOT_TOKEN`

## 如何获取 chat_id

1. 把 bot 拉进目标群组，或者直接私聊 bot
2. 发送一条消息
3. 打开：

```bash
https://api.telegram.org/bot<YOUR_BOT_TOKEN>/getUpdates
```

4. 在返回 JSON 中找到 `chat.id`

如果是频道，请先把 bot 加入频道并授予发送权限。

## OpenAI API Key 配置

在 `.env` 中设置：

```env
OPENAI_API_KEY=sk-...
OPENAI_MODEL=gpt-5.4-mini
```

系统会使用 `gpt-5.4-mini` 进行分析。

## 本地运行

```bash
python scheduler.py
```

也可以显式运行：

```bash
python main.py
```

系统会执行一次抓取和分析，然后结束。  
如果你要做持续轮询，应该交给 Render Cron Job。

## 测试运行

建议先做一次手动测试：

```bash
python -c "from crypto_alpha.scheduler import process_cycle; process_cycle()"
```

如果 X 抓取失败，优先检查：

- 账号名是否有效
- `snscrape` 是否可访问目标页面
- 网络是否正常

## 日志

日志默认写入：

- `logs/app.log`
- `logs/error.log`

可以直接查看：

```bash
type logs\app.log
type logs\error.log
```

## Render 部署教程

### 1. 连接 GitHub

1. 登录 Render
2. 点击 `New +`
3. 选择 `Cron Job`
4. 连接你的 GitHub 账号
5. 选择包含本项目的仓库

### 2. 创建 Cron Job

Render 会读取仓库根目录的 `render.yaml`。  
本项目已经配置为每 30 分钟执行一次：

```yaml
schedule: "*/30 * * * *"
```

启动命令为：

```bash
python main.py
```

### 3. 填写环境变量

在 Render 的 Environment 页面添加以下变量：

- `OPENAI_API_KEY`
- `TELEGRAM_BOT_TOKEN`
- `TELEGRAM_CHAT_ID`

如果你后续需要扩展，也可以补充：

- `DATABASE_PATH`
- `ACCOUNTS_FILE`
- `LOG_DIR`
- `POLL_INTERVAL_MINUTES`
- `LOOKBACK_MINUTES`
- `OPENAI_MODEL`

### 4. 查看日志

部署完成后，在 Render Cron Job 页面打开 `Logs` 即可查看：

- 运行日志
- 报错日志
- 每次执行的输出

### 5. 重新部署

当你更新代码并推送到 GitHub 后，Render 会自动重新部署。

如果你想手动触发：

1. 打开 Render 项目
2. 进入 Cron Job 详情页
3. 点击 `Manual Run` 或 `Deploy Latest Commit`

如果环境变量发生变化，保存后建议手动触发一次，确认配置已经生效。

## 去重

SQLite 表 `processed_tweets` 会记录已处理 `tweet_id`，避免重复推送。

## 高级功能说明

### 1. HIGH-CONVICTION SIGNAL

如果 30 分钟内 3 个以上 KOL 同时讨论同一 narrative，会在消息里标记 `HIGH-CONVICTION SIGNAL`。

### 2. SENTIMENT REVERSAL

系统会记录每个 KOL 的最近情绪状态。当同一账号观点从 bearish 反转到 bullish，或反向变化时，会标记 `SENTIMENT REVERSAL`。

### 3. 高频 token / narrative

系统会在 SQLite 中持续统计 token 频次，并记录 narrative cluster。

### 4. 评论区 reply

当前版本预留了扩展位，但 `snscrape` 对评论区的稳定抓取能力有限，因此默认以主推文为主。

### 5. 按 alpha 质量排序推送

系统按推文时间和分析结果综合处理，后续可以继续加入更细的排序策略。

## 结果格式

OpenAI 返回结构化 JSON：

```json
{
  "signal_strength": 1,
  "topic": "",
  "insight": "",
  "rewritten_post": ""
}
```

实际实现中还会保留 `labels`、`sentiment`、`tokens` 便于后续扩展。

## 说明

`snscrape` 对 X 的可用性会受到平台限制影响。  
这个项目已经把错误隔离在单条账号、单条推文和单个主循环中，不会因为一个账号失败而中断整体任务。
