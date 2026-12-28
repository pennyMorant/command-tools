# command-tools

个人命令工具库：一个入口 `kit`，每个命令一个文件。Mac 和 Linux 都能用，不用装别的东西。

## 一键安装

在服务器或自己的电脑上运行（Debian、Ubuntu 用 root 时会自动装好 git）：

```sh
curl -fsSL https://raw.githubusercontent.com/pennyMorant/command-tools/main/install.sh | bash
```

装在 `~/.command-tools`，之后在任何目录都能用 `kit`。再运行一次，或运行
`kit update`，就会更新。已经克隆了仓库的话，在里面运行 `./install.sh`。

## 命令目录

| 命令 | 作用 | 在哪里用 |
| --- | --- | --- |
| `kit ssh key` | 生成临时密钥并设置好，默认 24 小时失效 | 服务器或 Mac |
| `kit ssh revoke` | 收回密钥 | 服务器或 Mac |
| `kit server check` | 查看系统、资源、端口和域名指向，不做改动 | 服务器 |
| `kit mbc settings` | 逐项填写 MBC WalkWith 的 R2 信息 | 服务器 |
| `kit mbc install` | 安装 MBC WalkWith 的后端、网站和管理后台 | 服务器 |

## 使用

```sh
kit                          # 打开菜单，按编号选
kit help                     # 全部命令
kit help ssh key             # 一个命令的说明
kit server check             # 直接运行一个命令
kit copy server check        # 服务器上没装 kit 时：打包成一行，拿去粘贴运行
```

`kit copy` 在自己的电脑上用：服务器上不用安装工具库，在 SSH 软件里粘贴、回车就行。

## 增加命令

```sh
kit new 分类 命令
```

会新建 `commands/分类/命令.sh`，改好就能用，会自动出现在菜单和帮助里。
再在上面的命令目录里加一行。

```bash
# summary: 一句话说明
# where: server        server 只在服务器，mac 只在 Mac，any 都可以
# usage: kit 分类 命令 [--name 名字]

run() {
  ...
}
```

写的时候直接用 `lib/common.sh` 里的函数：

| 函数 | 用途 |
| --- | --- |
| `ask 问题 [默认值]`、`ask_secret 问题` | 提问；密码输入时不显示 |
| `confirm 问题` | 有改动之前先确认 |
| `option_value "$@"` | 取选项后面的值 |
| `ok`、`note`、`warn`、`die` | 完成、说明、提醒、报错并停止 |
| `as_root 命令` | 需要管理员权限时用 |
| `to_clipboard 文字` | 放进剪贴板 |

规则：

- 命令之间不互相调用；两个命令都要用的，放进 `lib/common.sh`。
- 不把密码、密钥、服务器地址写进文件，运行时再问。
- 要能在 macOS 自带的 bash 3.2 上运行。

## 结构

```text
kit             入口：菜单、帮助、运行、打包
lib/common.sh   公用函数，打包时会一起带上
commands/       每个分类一个文件夹，每个命令一个文件
tests/run.sh    测试，改完后运行一次
install.sh      在 ~/.local/bin 里放 kit 的链接
```
