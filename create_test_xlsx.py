# create_test_xlsx.py - 生成测试用 Excel 文件
import openpyxl
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side
from openpyxl.utils import get_column_letter
import os

wb = openpyxl.Workbook()

# ==================== Sheet 1: 测试数据 ====================
ws1 = wb.active
ws1.title = "测试数据"

# 标题行
ws1.merge_cells("A1:F1")
ws1["A1"] = "ONLYOFFICE 自测报表"
ws1["A1"].font = Font(name="Microsoft YaHei", size=16, bold=True, color="1F4E79")
ws1["A1"].alignment = Alignment(horizontal="center", vertical="center")
ws1.row_dimensions[1].height = 35

# 列头
headers = ["序号", "项目", "负责人", "状态", "开始日期", "备注"]
header_fill = PatternFill(start_color="4472C4", end_color="4472C4", fill_type="solid")
header_font = Font(name="Microsoft YaHei", size=11, bold=True, color="FFFFFF")

for col, h in enumerate(headers, 1):
    cell = ws1.cell(row=3, column=col, value=h)
    cell.font = header_font
    cell.fill = header_fill
    cell.alignment = Alignment(horizontal="center", vertical="center")

# 数据
data = [
    [1, "编译 Core 引擎", "张三", "完成", "2026-06-01", ""],
    [2, "编译 JS SDK", "李四", "完成", "2026-06-02", ""],
    [3, "部署测试环境", "王五", "进行中", "2026-07-01", "待MSVC安装"],
    [4, "单元测试 (word)", "张三", "未开始", "-", ""],
    [5, "单元测试 (cell)", "张三", "未开始", "-", ""],
    [6, "单元测试 (slide)", "李四", "未开始", "-", ""],
    [7, "集成测试", "王五", "未开始", "-", "依赖步骤3"],
    [8, "性能测试 (大文件渲染)", "张三", "未开始", "-", ""],
    [9, "兼容性测试 (多版本Office)", "李四", "未开始", "-", ""],
    [10, "发布 v8.2.2", "ALL", "未开始", "2026-08-01", ""],
]

status_colors = {
    "完成": "C6EFCE",
    "进行中": "FFEB9C",
    "未开始": "FFC7CE",
}

for row_idx, row_data in enumerate(data, 4):
    for col_idx, value in enumerate(row_data, 1):
        cell = ws1.cell(row=row_idx, column=col_idx, value=value)
        cell.font = Font(name="Microsoft YaHei", size=10)
        cell.alignment = Alignment(horizontal="center", vertical="center")
        # 状态列着色
        if col_idx == 4 and value in status_colors:
            cell.fill = PatternFill(start_color=status_colors[value], end_color=status_colors[value], fill_type="solid")

# 列宽
col_widths = [8, 30, 12, 12, 15, 25]
for i, w in enumerate(col_widths, 1):
    ws1.column_dimensions[get_column_letter(i)].width = w

# 边框
thin_border = Border(
    left=Side(style="thin"),
    right=Side(style="thin"),
    top=Side(style="thin"),
    bottom=Side(style="thin"),
)
for row in ws1.iter_rows(min_row=3, max_row=13, min_col=1, max_col=6):
    for cell in row:
        cell.border = thin_border

# ==================== Sheet 2: 构建日志 ====================
ws2 = wb.create_sheet("构建日志")

ws2.merge_cells("A1:D1")
ws2["A1"] = "构建日志 - ONLYOFFICE Desktop Editors v8.2.2"
ws2["A1"].font = Font(name="Microsoft YaHei", size=14, bold=True)
ws2["A1"].alignment = Alignment(horizontal="center")

ws2_headers = ["时间", "步骤", "状态", "备注"]
for col, h in enumerate(ws2_headers, 1):
    cell = ws2.cell(row=3, column=col, value=h)
    cell.font = Font(name="Microsoft YaHei", size=10, bold=True)
    cell.fill = PatternFill(start_color="D9E2F3", end_color="D9E2F3", fill_type="solid")

ws2.column_dimensions["A"].width = 20
ws2.column_dimensions["B"].width = 40
ws2.column_dimensions["C"].width = 12
ws2.column_dimensions["D"].width = 60

# ==================== Sheet 3: 配置信息 ====================
ws3 = wb.create_sheet("配置信息")

config_data = [
    ["配置项", "值"],
    ["产品名", "DesktopEditors"],
    ["版本号", "v8.2.2 (build:22)"],
    ["内核版本", "v9.2.1.0"],
    ["Qt 版本", "5.15.2"],
    ["编译器", "MSVC 2019"],
    ["C++ 标准", "C++17"],
    ["CEF 版本", "3.2526.1359.0"],
    ["目标平台", "Windows 64-bit"],
    ["许可证", "AGPL-3.0"],
]

for row_idx, (key, val) in enumerate(config_data, 1):
    ws3.cell(row=row_idx, column=1, value=key).font = Font(bold=True, name="Microsoft YaHei", size=10)
    ws3.cell(row=row_idx, column=2, value=val).font = Font(name="Microsoft YaHei", size=10)
    if row_idx == 1:
        ws3.cell(row=row_idx, column=1).fill = PatternFill(start_color="4472C4", end_color="4472C4", fill_type="solid")
        ws3.cell(row=row_idx, column=1).font = Font(bold=True, color="FFFFFF", size=10)
        ws3.cell(row=row_idx, column=2).fill = PatternFill(start_color="4472C4", end_color="4472C4", fill_type="solid")

ws3.column_dimensions["A"].width = 18
ws3.column_dimensions["B"].width = 30

# 保存
output_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "test.xlsx")
wb.save(output_path)
print(f"测试 Excel 已生成: {output_path}")
