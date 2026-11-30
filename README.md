# APB 寄存器模块 UVM 验证环境

一个 APB3 从设备（4 个 32 位寄存器）的完整 UVM 验证环境：clocking block 驱动、RAL 寄存器模型作为参考模型、scoreboard 自动比对、功能覆盖率、SVA 协议检查，以及多种子回归 + urg 覆盖率合并。

工具：VCS / Verdi O-2018.09-SP2，UVM 1.2。

## DUT

| 地址 | 寄存器 | 访问 | 说明 |
|---|---|---|---|
| 0x00 | ctrl  | RW | en[0] / mode[2:1] / rsvd[31:3] |
| 0x04 | data0 | RW | |
| 0x08 | data1 | RW | |
| 0x0C | id    | RO | 复位值 0x5A5A0001，写 → PSLVERR |
| > 0x0C | —   | — | 非法地址 → PSLVERR |

默认 PREADY 恒为 1；`+define+WAIT_STATES` 时 DUT 用 8 位 LFSR 在每笔传输随机插入 0~3 个等待周期（PREADY 拉低）。写只在完成拍（ACCESS && PREADY）生效一次，PSLVERR 也只在完成拍输出，读为组合输出。

## 环境结构

```
 tb_top
 ├─ apb_regs (DUT)        ── apb_if (drv_cb / mon_cb) ──┐
 ├─ apb_checker (SVA ×6)  ── 只看总线                    │
 └─ uvm_test_top                                         │
    └─ env                                               │
       ├─ agt: sqr → drv ─(drv_cb)───────────────────────┤
       │        mon ←──────(mon_cb)──────────────────────┘
       │         │ ap
       │         ├──→ scb ──(先比对)──→ predictor ──→ regm 镜像值
       │         └──→ cov (covergroup)
       └─ regm (RAL) + adapter，map.set_sequencer(agt.sqr)
```

- **参考模型 = RAL**：scoreboard 读事务和 `get_mirrored_value()` 比对，地址/只读属性用 `get_reg_by_offset` / `get_rights` 判断期望的 PSLVERR。
- **比对顺序**：monitor → scoreboard 先比对 → 再转给 `uvm_reg_predictor` 更新镜像。如果 predictor 先收到，镜像会先被读回的值覆盖，比对就失效了；一个 analysis port 连多个接收方时顺序不确定，所以串成链。
- **clocking block**：driver 走 `drv_cb`（output #1、input #1step），monitor 走只读的 `mon_cb`，消除采样竞争。
- **SVA**（apb_checker）：SETUP→ACCESS、PENABLE 不跳 SETUP、ACCESS 期间信号稳定、完成后 PENABLE 拉低、PSLVERR 只在完成拍出现、PREADY 为低时必须保持 ACCESS。
- **等待周期**：driver 在 ACCESS 拍循环等 PREADY；monitor 统计每笔的等待拍数（`waits`）。
- **背靠背传输**：transaction 带 `gap`（传输前的 IDLE 拍数，随机 0~3，0 = 背靠背）。driver 完成一笔后用 `try_next_item` 看下一笔是否已就绪，`gap==0` 就在完成沿直接进入下一笔 SETUP，不回 IDLE。RAL 产生的事务不随机化，`gap` 默认 1，时序与原来一致。
- **active / passive**：agent 在 `build_phase` 里用 `get_is_active()` 判断，ACTIVE 时建 sqr + drv + mon，PASSIVE 时只建 mon；env 只在 ACTIVE 时才 `set_sequencer`。`apb_passive_test` 通过 config_db 把 agt 设成 PASSIVE，由 tb_top 里的纯 SV `ext_master` 驱动总线（相当于 SoC 里的 CPU 等其他主设备），scoreboard、predictor、覆盖率照常工作，即镜像值能跟踪不是自己发起的访问。用于模块集成进 SoC 后复用同一套 env。

## 目录

```
rtl/apb_regs.sv          DUT（+define+DUT_BUG 注入写 data0 时 +1 的 bug；+define+WAIT_STATES 随机等待）
tb/apb_if.sv             interface + clocking block + modport
tb/apb_checker.sv        SVA 协议检查
tb/apb_pkg.sv            package，按依赖顺序 include 下面所有 class
tb/apb_tr.sv             transaction（地址 / gap dist 约束；+define+FIX_DATA 补角落值）
tb/apb_seq_lib.sv        随机 sequence（+N=笔数）
tb/apb_driver.sv / apb_monitor.sv / apb_agent.sv
tb/apb_reg_model.sv      reg_ctrl / reg_data / reg_id / apb_reg_block
tb/apb_adapter.sv        reg2bus / bus2reg（PSLVERR → UVM_NOT_OK）
tb/apb_scoreboard.sv     以 RAL 为参考的 scoreboard
tb/apb_cov.sv            uvm_subscriber + covergroup
tb/apb_env.sv
tb/apb_ral_seq.sv        寄存器级定向序列（write/read/mirror/poke/peek）
tb/apb_tests.sv          apb_base_test / ral_test / apb_rand_test / apb_passive_test
tb/tb_top.sv             时钟复位、DUT、checker、ext_master（只在 passive 测试中启动）
sim/filelist.f  sim/run.sh  sim/run_regr.sh
```

## 运行（在 sim/ 目录下）

```bash
chmod +x run.sh run_regr.sh
./run.sh                                   # ral_test
./run.sh apb_rand_test 3                   # 随机测试，种子 3
./run.sh ral_test 1 +define+DUT_BUG        # 注入 DUT bug
./run_regr.sh 10                           # 10 个种子回归 + urg 合并覆盖率
./run_regr.sh 10 +define+FIX_DATA          # 加角落值约束后回归
./run.sh apb_rand_test 3 +define+WAIT_STATES                  # DUT 随机等待
./run_regr.sh 10 "+define+FIX_DATA +define+WAIT_STATES"      # 完整回归
./run.sh apb_passive_test                  # agent passive，ext_master 驱动
```

## 测试与实测结果

| 测试 | 命令 | 结果 |
|---|---|---|
| ral_test | `./run.sh` | 时序与加入等待/背靠背前完全一致（RAL 事务 gap 默认 1），SCB pass=10 fail=0，ERROR 0，325ns 结束 |
| apb_rand_test seed 3 | `./run.sh apb_rand_test 3` | SCB pass=20 fail=0，ERROR 0；gap=0 的传输完成间隔为 20ns（2 拍），确认背靠背生效 |
| apb_rand_test seed 3 + 等待 | `./run.sh apb_rand_test 3 +define+WAIT_STATES` | SCB pass=20 fail=0，ERROR 0，SVA R1~R6 无报错，915ns 结束 |
| apb_passive_test | `./run.sh apb_passive_test` | agent 只有 mon，总线由 tb 的 ext_master 驱动；SCB PASS ×5（45/75/105/135/165ns），读 04 得 a5、读 0C 得 5a5a0001、写 0C 与读 20 均 err=1，pass=5 fail=0，ERROR 0，185ns 结束 |

时序核对：每笔完成时刻间隔 = 20ns + 10ns × gap + 10ns × waits，WAIT_STATES 下 20 笔全部符合；写非法地址 0x20 时等待 3 拍后在完成拍给出 PSLVERR。

| 功能覆盖率 | total | addr | dir | err | cross | raw | wdata | gap | waits | dir×waits |
|---|---|---|---|---|---|---|---|---|---|---|
| ral_test | 68.5 | 80 | 100 | 100 | 70 | 100 | 66.7 | 33.3 | 33.3 | 33.3 |
| rand seed 3 | 75.6 | 100 | 100 | 100 | 80 | 100 | 33.3 | 100 | 33.3 | 33.3 |
| rand seed 3 + WAIT_STATES | 90.4 | 100 | 100 | 100 | 80 | 100 | 33.3 | 100 | 100 | 100 |
| passive_test | 64.1 | 60 | 100 | 100 | 50 | 100 | 33.3 | 66.7 | 33.3 | 33.3 |

ral_test 是寄存器级定向测试，不负责协议场景，gap / waits 低是预期的。

DUT_BUG 实测（加入等待/背靠背之前的版本）：

| 测试 | 结果 |
|---|---|
| ral_test | 95ns RegModel mirror 报错 + SCB FAIL（读 a6 期望 a5），ERROR 2 |
| apb_rand_test seed 3 | 365ns SCB FAIL（读 6ccecc4c 期望 6ccecc4b），pass=19 fail=1 |

## 覆盖率与补洞

- covergroup：地址（4 寄存器 + 非法区间）、读/写、PSLVERR、地址×读写 cross、写后读同地址（raw）、写数据角落值（0 / 全 1）、传输间隔（背靠背 / 1 拍 / 2~3 拍）、等待拍数（0 / 1 / 2~3）、读写×等待拍数 cross。
- 发现的覆盖洞：32 位随机数据几乎打不到 0 和 0xFFFFFFFF，wdata 只有 33.3%；加 `+define+FIX_DATA` 的 dist 约束补上。
- 发现的覆盖洞：DUT 默认 PREADY 恒为 1，waits 只打到 0 拍（33.3%），说明 driver 的等待循环、SVA R3/R6 在等待期间的检查都没被真正测到；DUT 加 `+define+WAIT_STATES` 随机插入等待后，同一种子 waits 和 读写×等待 cross 都到 100%，total 75.6% → 90.4%，scoreboard 和断言全部通过。
- 多种子回归：编译一次，每个种子 `-cm_name seedN`，最后 `urg -dir simv.vdb` 合并。

## Bug 案例

注入 bug：DUT 写 data0 时存入 `pwdata + 1`。

- 定向测试：`mirror(UVM_CHECK)` 读回 data0 与镜像值不符，RegModel 报错；scoreboard 同时报 FAIL；后门 `peek` 读出 DUT 内部就是错值，定位到写路径。
- 随机测试：不调 mirror，由 scoreboard 在读 data0 时发现比写入值多 1。
- （以下时刻为加入等待/背靠背之前的版本）同一次随机测试中，155ns 的那次错误写被 185ns 的写覆盖、中间没有读，因此没暴露——说明只写不读发现不了 bug，这也是覆盖率里设置 "写后读同地址"（raw）的原因。
