# A shallow struct copy aliases its slice, so a before/after comparison sees no change

## 现象

`cmd/normalize-phones` 第一次 dry run 对 707 张卡片报 "需改写 0 张"，可同样的规则
用 Python 逐条扫回环 API 时算出 756 条电话需要改。命令没报错、没崩，只是"什么
都没发现"——这种静默的 no-op 比报错更难发现。

## 原因

```go
next := *c                                   // 浅拷贝：Phones 仍指向同一底层数组
next.Phones = phonenum.Normalize(c.Phones)   // Normalize 就地写 list[i].Value
if sameValues(c.Phones, next.Phones) {       // c.Phones 已被改，永远相等
    continue
}
```

`Normalize` 是 `for i := range list { list[i].Value = ... }`，就地写回。`next := *c`
只复制了 slice header（指针、长度、容量），`next.Phones` 与 `c.Phones` 共享底层
数组；调用之后"改前"和"改后"是同一份数据，比较必然相等，于是每张卡都被判为
"无需改写"。

## 正确做法

比较"改前/改后"之前，先复制 slice 再交给会就地修改的函数：

```go
next := *c
next.Phones = phonenum.Normalize(append([]model.Phone(nil), c.Phones...))
```

或者让 `Normalize` 返回新 slice、内部不改入参。两种都行，关键是不能让"改前"
和"改后"共享底层数组。

## 下一次怎么发现

- dry run 的"改动数"要和独立算出的预期比：已知有一批数据需要改而命令报 0，
  先怀疑比较的两个对象被别名，而不是"数据恰好没问题"。
- 写 migrate/清理类命令时，扫描阶段保存原值的**副本或原始字节**，不要保存指向
  原对象的 slice/map；随后用副本做 diff。
- 加一条断言（测试或脚本）：拿一条已知会变的样本跑一遍，改动数必须 > 0。

## 相关

- 2026-12-16 Contact CT-21 电话落盘归一化（`make normalize-phones`），项目 lesson
  `20261216-normalize-noop-shallow-copy`。
