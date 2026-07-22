## argocd-example-apps
```bash
git remote -v
gitlab  git@gitlab.yourcompany.cn:gitlabusername/argocd-example-apps.git (fetch)
gitlab  git@gitlab.yourcompany.cn:gitlabusername/argocd-example-apps.git (push)
origin  git@github.com:usernameisnull/argocd-example-apps.git (fetch)
origin  git@github.com:usernameisnull/argocd-example-apps.git (push)
upstream        git@github.com:argoproj/argocd-example-apps.git (fetch)
upstream        git@github.com:argoproj/argocd-example-apps.git (push)

git push gitlab upstream/master:refs/heads/master
Enumerating objects: 573, done.
Counting objects: 100% (573/573), done.
Delta compression using up to 16 threads
Compressing objects: 100% (297/297), done.
Writing objects: 100% (573/573), 121.46 KiB | 1.50 MiB/s, done.
Total 573 (delta 271), reused 551 (delta 249), pack-reused 0 (from 0)
remote: Resolving deltas: 100% (271/271), done.
To gitlab.yourcompany.cn:gitlabusername/argocd-example-apps.git
* [new branch]      upstream/master -> master
```

## argocd命令行登录
查看svc
```bash
kubectl get svc
NAME                                      TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)                      AGE
...
argocd-server-np                          NodePort    xxxx    <none>        80:31068/TCP,443:30465/TCP   53m
```
argocd login
```bash
argocd login k8s_master_ip:30465                                                                                                                                     \
WARNING: server certificate had error: error creating connection: tls: failed to verify certificate: x509: cannot validate certificate for 10.6.178.178 because it doesn't contain any IP SANs. Proceed insecurely (y/n)? y
Username: admin
Password:
'admin:login' logged in successfully
Context 'k8s_master_ip:30465' updated
```

## 创建例子
```bash
argocd app create guestbook \
  --repo https://gitlab.yourcompany.cn/gitlabusername/argocd-example-apps.git \
  --path guestbook \
  --dest-server https://kubernetes.default.svc \
  --dest-namespace default
application 'guestbook' created
```