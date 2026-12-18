# 你好网页 · Hello Greeting Page

一个极简但**已做完整 SEO 的**打招呼网页：输入名字 → 生成「你好，某某！」。
纯前端静态站，零依赖、可离线打开、可直接部署到任意静态托管并被搜索引擎抓取。

![预览](og-image.png)

---

## 目录结构

| 文件 | 作用 |
|---|---|
| `index.html` | 页面本体（含 title / description / canonical / OG / Twitter 卡片 / JSON-LD 结构化数据） |
| `robots.txt` | 爬虫放行规则 + sitemap 声明 |
| `sitemap.xml` | 站点地图 |
| `404.html` | 自定义 404（带 `noindex`，避免污染索引） |
| `og-image.png` | 1200×630 社交分享图 |
| `site.webmanifest` | PWA manifest |
| `_headers` | Cloudflare Pages 用：安全头 + 缓存策略 |
| `og-source.html` | 生成分享图的源文件（不参与部署） |
| `serve.ps1` / `1-serve.cmd` | 本地预览服务器（不用装 Python/Node） |
| `set-domain.ps1` / `2-set-domain.cmd` | 把域名回填进页面、robots、sitemap |
| `deploy-github-pages.ps1` / `3-deploy-github.cmd` | git 部署到 GitHub Pages |
| `deploy-cloudflare.ps1` | wrangler 部署到 Cloudflare Pages（需 Node） |
| `submit-indexnow.ps1` / `4-submit-indexnow.cmd` | 通过 IndexNow 主动推送收录（Bing/Yandex） |
| `SEO-CHECKLIST.md` | **完整上线与收录操作手册，先读这个** |

---

## 30 秒本地跑起来

```powershell
.\1-serve.cmd
# 浏览器打开 http://127.0.0.1:8099/
```

或者直接双击 `index.html`（`file://` 也能用，但搜索引擎抓不到，仅适合本地看）。

---

## 永久线上地址（GitHub Pages）✅ 已部署

**https://lucky188-lu.github.io/hello-web/**

| 项 | 状态 |
|---|---|
| 仓库 | https://github.com/lucky188-lu/hello-web |
| 分支/目录 | `main` / root（`.nojekyll` 已加，跳过 Jekyll） |
| HTTPS | 已强制 |
| 自定义 404 | 已生效（`custom_404: true`） |
| 收录提交 | IndexNow 已提交（HTTP 202 Accepted） |
| 特点 | 电脑关机、换网络都不影响；地址永久不变 |

### 更新内容后如何发布

```powershell
git add -A
git commit -m "update"
git push
# 等 30~60 秒 Pages 自动重建
```

> 注意：项目站点部署在 `/hello-web/` 子路径下，所以页面里的资源引用必须用**相对路径**
> （`site.webmanifest`、`sitemap.xml`、`robots.txt`），不能用 `/xxx` 这种根路径，否则会 404。
> 当前文件已按此修正，`canonical` 等绝对 URL 由 `set-domain.ps1` 带上子路径回填。

---

## 手机用流量、任何地方都能打开（公网临时地址）

```powershell
.\start-public.cmd
```

它会做两件事：启动本地 8099 静态服务 + 启动 Cloudflare 临时隧道（`tools\cloudflared.exe`），
窗口里会打印一个 `https://xxxx.trycloudflare.com` 地址，**手机在任何网络下都能打开**，不受 WiFi 和防火墙影响。

| 项 | 说明 |
|---|---|
| 前提 | `start-public.cmd` 窗口必须保持打开，关掉地址立即失效 |
| 地址 | 每次重启会变，是一次性随机域名 |
| 可用性 | 免账号快速隧道，Cloudflare 不承诺 uptime |
| 电脑睡眠/关机 | 地址失效 |
| 能否被搜索引擎收录 | **不能**。临时随机域名会变，不在索引里 |

需要**永久固定地址**，就得用有账号的静态托管（GitHub Pages / Cloudflare Pages / Netlify）或自有域名，
见 [SEO-CHECKLIST.md](SEO-CHECKLIST.md)。

---

## 上线三步

```powershell
# 1. 部署（以 GitHub Pages 为例）
.\3-deploy-github.cmd "https://<用户名>.github.io/hello-web" "https://github.com/<用户名>/hello-web.git"

# 2. 回填域名（部署后若地址有变，重跑一次）
.\2-set-domain.cmd https://你的域名

# 3. 提交收录
.\4-submit-indexnow.cmd https://你的域名
```

**完整的收录流程、提交入口、关键词策略、踩坑清单 → 见 [SEO-CHECKLIST.md](SEO-CHECKLIST.md)**

---

## 已验证的功能

- ✅ 输入名字 → 点按钮/回车 → 显示「你好，小明！」
- ✅ 留空 → 显示「你好，世界！」
- ✅ 单个 H1、H2/H3 分层、600+ 字可索引正文
- ✅ JSON-LD `WebApplication` + `FAQPage` 均能被 `JSON.parse` 解析
- ✅ canonical / og:url / og:image 均为绝对 URL
- ✅ 本地 HTTP 全链路：`/` `robots.txt` `sitemap.xml` `og-image.png` `site.webmanifest` 返回 200，未知路径返回自定义 404
- ✅ 分享图为真实渲染的 1200×630 PNG
- ✅ 响应式布局 + 键盘操作 + 读屏播报（`aria-live`）

---

## 技术说明

- 无框架、无构建步骤、无外部请求，单文件 HTML 即可运行
- 所有占位域名统一写作 `https://__DOMAIN__`，由 `set-domain.ps1` 一键替换，避免出现相对路径污染 canonical 的问题
- PowerShell 脚本均以 **UTF-8 with BOM** 保存，保证 Windows PowerShell 5.1 下中文不乱码
- 脚本均已通过执行策略绕过包装（`.cmd`），无需手动改 ExecutionPolicy