# 让这个「你好网页」被搜索引擎搜到

本目录已经是**可直接上线**的形态：页面 + FAQ 结构化数据 + robots.txt + sitemap.xml + 1200×630 分享图 + 一键部署/提交脚本。

---

## 一、先明确一件事：收录 ≠ 排名

| 概念 | 含义 | 能做到吗 |
|---|---|---|
| **收录（indexed）** | 搜索引擎把网址存进数据库，`site:你的域名` 能查到 | ✅ 上线 + 提交后 1 天~3 周基本都能进 |
| **排名（ranking）** | 搜某个词时排第几 | 搜「你好」这种超级通用词，新站基本进不了前 10 页；搜**长尾词**才有机会 |

所以策略不是去抢「你好」，而是围绕**意图明确的长尾词**做内容。当前页面已经按这个思路埋了词：

| 建议主攻词 | 用户搜它想干嘛 | 页面现有覆盖 |
|---|---|---|
| 在线打招呼小工具 | 找一个点开就能用的打招呼页面 | title + H1 + 正文 |
| 输入名字生成问候语 | 想要「输入→生成」的交互 | description + 使用说明段 |
| 你好网页 / hello 网页 | 找同类极简 demo | 标题、footer、JSON-LD |
| greeting generator 免登录 | 英文长尾，竞争更小 | keywords + og:description |
| 网页打招呼 demo / 练手项目 | 学习者找示例代码 | 「特点」「使用方法」段 |

> 想更快出效果：把词做得更具体，例如「给小朋友演示的打招呼网页」「教师节问候页面模板」。词越具体，越容易排上去。

---

## 二、上线：选一条路（三条都不花钱）

| 方案 | 是否需要装东西 | 国内访问 | 百度收录友好度 | 适合谁 |
|---|---|---|---|---|
| **GitHub Pages** | 只需 git（你已装 2.56.1） | 一般，偶有波动 | 中低 | 想用 git 管版本、顺手放代码 |
| **Cloudflare Pages（网页直传）** | 什么都不用装 | 波动较大 | 中低 | 想最快上线，拖个 zip 完事 |
| **国内主机 + 已备案域名** | 需要买域名/主机 | 快 | **高** | 真正想让国内用户和百度稳定搜到 |

### 路线 A：GitHub Pages（推荐先用这个验证全流程）

```powershell
# 1) 到 github.com 新建一个**空**仓库，名字hello-web（不要勾 README）
# 2) 在 HelloSeo 目录里执行（把 <用户名> 换成你的）：
.\3-deploy-github.cmd "https://<用户名>.github.io/hello-web" "https://github.com/<用户名>/hello-web.git"
# 3) 仓库 Settings → Pages → Source: Deploy from a branch → Branch: main → / (root) → Save
# 4) 等 1~2 分钟，打开 https://<用户名>.github.io/hello-web
```

### 路线 B：Cloudflare Pages（零工具，纯网页操作）

1. `.\2-set-domain.cmd https://hello-web.pages.dev`（域名先用占位假设，部署后可再改）
2. 把本目录打包成 zip
3. 打开 Cloudflare Dashboard → Workers & Pages → Create → Pages → **Upload assets**
4. 拖入 zip，项目名填 `hello-web` → Deploy
5. 拿到真实地址后，重新执行一次 `.\2-set-domain.cmd https://真实地址`，再次上传

> 装了 Node.js 的话也可以用 `.\deploy-cloudflare.ps1`，一条命令搞定（wrangler 会自动登录授权）。

### 路线 C：国内主机（唯一能让百度稳定收录的路线）

需要：已备案域名 + 任意静态空间（阿里云 OSS / 腾讯云 COS / 轻量服务器）。
把目录内所有文件上传到网站根目录即可，无需任何后端。备案是国内搜索引擎收录的硬门槛，绕不开。

---

## 三、回填域名（关键一步，漏了就白做）

```powershell
.\2-set-domain.cmd https://你的真实域名
```

它会替换 3 个文件里的 `https://__DOMAIN__`：

| 文件 | 被替换的位置 | 检查方式 |
|---|---|---|
| `index.html` | canonical、og:url、og:image、JSON-LD 的 url | 浏览器查看源代码搜 `canonical` |
| `robots.txt` | `Sitemap:` 那一行 | 访问 `你的域名/robots.txt` |
| `sitemap.xml` | `<loc>` | 访问 `你的域名/sitemap.xml` |

**三个地方必须是同一个域名**，否则搜索引擎会认为 sitemap 不属于该站而丢弃。

---

## 四、提交给搜索引擎

### 1. Google（量最大）

1. 打开 <https://search.google.com/search-console>
2. 添加资源 → 选「网址前缀」→ 填 `https://你的域名/`
3. 验证所有权：GitHub Pages / Cloudflare 用 **HTML 标记**最省事，把给的 `<meta>` 粘进 `index.html` 的 `<head>` 再部署
4. 左侧「站点地图」→ 提交 `sitemap.xml`
5. 左侧「网址检查」→ 输入首页 → 点「请求编入索引」（每天有额度，别狂点）

### 2. Bing（收录最快，且能带动 DuckDuckGo）

1. <https://www.bing.com/webmasters> → 添加站点
2. 提交 `sitemap.xml`
3. 额外开挂：跑本项目的 IndexNow 脚本，主动推送

```powershell
.\4-submit-indexnow.cmd https://你的域名
```

脚本会：生成 key 文件 → 自检 `https://你的域名/<key>.txt` 可访问 → POST 到 `api.indexnow.org`。
**注意**：key 文件必须已经部署到线上，否则返回 403。

### 3. 百度（国内）

1. <https://ziyuan.baidu.com> → 添加站点 → 验证
2. 提交 sitemap
3. 现实提醒：`*.github.io` / `*.pages.dev` 这类境外免费子域，百度收录率很低；要稳定被百度搜到，走路线 C。

### 4. 其他

- Yandex：<https://webmaster.yandex.com>（IndexNow 已覆盖）
- 360 / 搜狗：各有站长平台，提交 sitemap 即可（权重有限，可选）

---

## 五、验证是否真的被搜到

上线并提交后，按时间顺序验证：

```text
第 1 天   site:你的域名            → 大概率还没有
第 2~7 天 搜完整 URL              → Google 常已能搜到
第 1~3 周 site:你的域名            → 应出现结果
```

具体检查工具：

| 用途 | 地址 |
|---|---|
| Google 收录查询 | `site:你的域名` |
| Google 结构化数据校验 | <https://search.google.com/test/rich-results> |
| Bing 收录查询 | `site:你的域名` |
| 分享卡片预览 | <https://www.opengraph.xyz/> 或发到 Telegram 看预览 |
| 移动端体验 | <https://pagespeed.web.dev/> |

本地自检（不需要联网）：

```powershell
.\1-serve.cmd
# 然后访问：
#   http://127.0.0.1:8099/             页面
#   http://127.0.0.1:8099/robots.txt   应为 200
#   http://127.0.0.1:8099/sitemap.xml  应为 200
#   http://127.0.0.1:8099/任意不存在路径  应为 404 页面
```

---

## 六、想更快被收录？外链最有效

搜索引擎发现新站的路径主要是「别人链过来」。零成本做法：

1. **GitHub 仓库的 Description / README** 写上站点地址（GitHub 本身权重极高）
2. 在知乎、V2EX、掘金、博客、微博发一条带链接的介绍
3. 提交到导航站/工具站目录（如各种「在线工具集合」列表）
4. 发到自己的社交账号、论坛签名

一个来自 GitHub 或个人博客的外链，效果往往大于反复提交 sitemap。

---

## 七、常见坑（都已在项目里规避）

| 坑 | 后果 | 本项目处理 |
|---|---|---|
| canonical 写成相对路径 `/` | 多域名/预览域名互相抢权重 | 用绝对 URL，由脚本回填 |
| `robots.txt` 里禁止抓取 | 完全不收录 | 显式 `Allow: /` |
| sitemap 的 loc 与实际域名不一致 | sitemap 被判无效 | 脚本统一替换 |
| 页面只有一屏没有文字 | 蜘蛛抓不到内容，无词可排 | 加了 600+ 字说明 + FAQ 结构化数据 |
| 没有 H1 或多个 H1 | 主题不明确 | 单个 H1，H2/H3 分层 |
| 缺 og:image | 分享卡片空白，点击率低 | 已生成 1200×630 PNG |
| 用 `file://` 直接打开就给搜索引擎看 | 抓不到 | 必须部署到 http(s) |
| JS 渲染全部内容 | 部分爬虫抓不到 | 正文是静态 HTML，JS 只做交互 |

---

## 八、一句话总结

**代码这边已经做完了，剩下的全是「你需要账号」的动作**：选托管 → 部署 → 回填域名 → 提交 sitemap → 造一两个外链。做完这五步，`site:你的域名` 在一到三周内会出现结果；想搜关键词排名，就按第一节的长尾词继续加内容。