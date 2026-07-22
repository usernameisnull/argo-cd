# Argo CD 常见问答

## 内部gitlab无法访问
获取gitlab的信息
```bash
ssh-keyscan -t ed25519,ecdsa,rsa your_gitlab
# ssh-keyscan 的作用是获取远程 SSH 服务器的公钥（Host Key），通常用于生成 known_hosts 文件，避免首次连接时出现交互确认。
# 也可以直接扫出所有的公钥
ssh-keyscan your_gitlab
```
在argocd的页面:
```text
dashboard->Settings->Repository certificates and known hosts->ADD SSH KNOWN HOSTS
# 最后一行不要有换行
```

`Repository certificates and known hosts`有一些内置的, 是在`argocd-ssh-known-hosts-cm`cm里(mine/argocd-ssh-known-hosts.cm.yaml), 在页面上添加的也是append到这个cm

添加仓库的连接, 很多application部署失败就是因为根本没有连接上gitlab之类的仓库
```text
dashboard->Settings->CONNECT REPO
```
会有一个repo-860063526类似的secret, 其实手动在后面加一个secret(mine/connect-repo.secret.yaml)也可以起到类似的作用

## 安装
```bash
k apply -n argocd --server-side --force-conflicts -f mine/install.yaml
```

一定要有`--server-side --force-conflicts`, 不然会报:
```text
The CustomResourceDefinition "applicationsets.argoproj.io" is invalid: metadata.annotations: Too long: must have at most 262144 bytes
```
会没有`applicationsets.argoproj.io`这个crd, 会导致类似的pod `Pod: argocd-applicationset-controller-5bb8b55f98-kssql`不断的重启


## 1. 项目会打包出几个镜像？

Argo CD 项目自身的核心构建产物是 **1 个业务镜像**：

```text
quay.io/argoproj/argocd:<tag>
```

同一个镜像中包含多个运行组件和 CLI，包括：

- `argocd-server`
- `argocd-repo-server`
- `argocd-application-controller`
- `argocd-dex`
- `argocd` CLI
- 内嵌的 Web UI

完整安装时，默认还会使用两个外部镜像：

- Dex：`ghcr.io/dexidp/dex:<version>`
- Redis：`public.ecr.aws/docker/library/redis:<version>`

因此可以这样理解：

- Argo CD 自身构建：1 个核心镜像
- 默认完整部署：3 个主要运行时镜像（Argo CD、Dex、Redis）
- `test-tools`、`builder` 等属于开发或 CI 辅助镜像

镜像构建逻辑见项目根目录的 [`Makefile`](../Makefile) 和 [`Dockerfile`](../Dockerfile)。

## 2. 有 Dashboard 可以访问吗？

有。Argo CD 的 Web Dashboard 由 `argocd-server` 提供，Web UI 已经打包进 Argo CD 主镜像。

如果服务尚未通过 Ingress 或 LoadBalancer 暴露，可以使用端口转发：

```bash
kubectl port-forward svc/argocd-server -n argocd 8080:443
```

然后浏览器访问：

```text
https://localhost:8080
```

相关说明见 [`docs/getting_started.md`](../docs/getting_started.md)。

## 3. Dashboard 的用户名和密码是什么？

默认用户名是：

```text
admin
```

密码是在安装时自动生成的，不是固定密码。可以使用 Argo CD CLI 获取：

```bash
argocd admin initial-password -n argocd
```

也可以直接读取 Kubernetes Secret。

Linux/macOS：

```bash
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d
```

PowerShell：

```powershell
kubectl -n argocd get secret argocd-initial-admin-secret `
  -o jsonpath="{.data.password}" | % {
    [System.Text.Encoding]::UTF8.GetString(
      [System.Convert]::FromBase64String($_)
    )
  }
```

首次登录后建议立即修改密码。

## 4. `argocd admin initial-password` 需要在 Pod 里执行吗？

不需要。该命令可以在本地终端执行，但本地需要满足：

- 已安装 `argocd` CLI
- 当前 `kubectl` context 指向目标 Kubernetes 集群
- 当前用户有权限读取 `argocd` 命名空间中的 Secret

该命令本质上是通过 Kubernetes API 读取 `argocd-initial-admin-secret`，不要求进入任何 Pod。

## 5. `argocd` 命令行工具在哪里下载？

`argocd` CLI 就是本项目编译出来的命令行工具，源码入口为 `./cmd`，仓库中的 `make cli` 目标可以构建它。

推荐从官方 Release 页面下载对应平台的二进制文件：

<https://github.com/argoproj/argo-cd/releases>

Windows PowerShell 示例：

```powershell
$version = (Invoke-RestMethod https://api.github.com/repos/argoproj/argo-cd/releases/latest).tag_name
$url = "https://github.com/argoproj/argo-cd/releases/download/$version/argocd-windows-amd64.exe"
Invoke-WebRequest -Uri $url -OutFile .\argocd.exe
```

验证客户端是否可用：

```powershell
.\argocd.exe version --client
```

如果希望直接运行 `argocd`，需要将 `argocd.exe` 所在目录加入系统 `PATH`。

官方安装文档：

<https://argo-cd.readthedocs.io/en/latest/cli_installation/>

CLI 版本最好与 Kubernetes 中运行的 Argo CD 版本保持一致或接近。
