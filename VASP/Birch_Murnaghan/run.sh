#!/bin/bash
# ======================= 用户配置 =======================
start=0.94
end=1.06
step=0.005
vasp_files=("INCAR" "KPOINTS" "POTCAR" "submit.sh")
# ======================================================

# 检查 POSCAR 文件是否存在
[ -f POSCAR ] || { echo "错误: 当前目录未找到 POSCAR 文件"; exit 1; }

echo "正在创建晶格缩放目录 (缩放系数: $start 到 $end, 步长 $step)..."

# 使用 seq 命令生成缩放因子序列
for i in $(seq $start $step $end); do
    # 格式化数字以确保一致性 (例如 1.1 -> 1.1000)
    i=$(printf "%.4f" "$i")
    # 将点号替换为 'p' 以创建合法的目录名 (例如 scale_1.1000 -> scale_1p1000)
    dir_name="scale_${i//./p}"
    target_dir="../$dir_name"

    # 检查目标目录是否已存在
    if [ -d "$target_dir" ]; then
        echo "目录 $target_dir 已存在。"
        # 进一步检查计算是否已完成 (检查 OUTCAR 是否存在并且包含完成标志)
        if [ -f "$target_dir/OUTCAR" ] && grep -q "writing wavefunctions" "$target_dir/OUTCAR"; then
            echo "  计算已完成，正在收集数据..."
            energy=$(grep "energy without entropy" "$target_dir/OUTCAR" | tail -n 1 | awk '{print $NF}')
            echo "$i $energy" >> energy.txt
            echo "  目录 $target_dir 的能量: $energy eV"
            continue # 跳过此目录，处理下一个
        else
            echo "  计算未完成或 OUTCAR 异常，将删除旧目录并重新运行。"
            # 【修复】如果目录存在但计算未完成，需要先删除它，否则后续的 mv 命令会失败
            rm -rf "$target_dir"
        fi
    fi

    # 【修复】在复制文件之前，必须先创建目录。这是导致你看到错误的核心原因。
    mkdir "$dir_name" || { echo "创建目录 $dir_name 失败，已跳过。"; continue; }

    # 循环复制所有 VASP 相关文件
    for f in "${vasp_files[@]}"; do
        if [ -f "$f" ]; then
            cp "$f" "$dir_name/"
        else
            # 如果配置文件不存在，给出警告而不是直接失败
            echo "  警告: 未找到文件 $f，跳过复制。"
        fi
    done

    # 使用 awk 修改 POSCAR 的第二行（晶格常数），并输出到新目录
    awk -v scale="$i" 'NR==2{print scale; next}1' POSCAR > "$dir_name/POSCAR"

    # 将新创建并填充好的目录移动到上一级
    mv "$dir_name" ../

    # 进入目标目录并提交计算任务，抑制输出以保持终端整洁
    (cd "$target_dir" && sbatch submit.sh > /dev/null 2>&1)
    echo "已提交任务: $target_dir (缩放因子: $i)"
done

echo -e "\n全部任务提交完成！"
