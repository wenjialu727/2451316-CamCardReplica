# -*- coding: utf-8 -*-
"""Render the 40-card fictional business card dataset with Ground Truth.

Single source of truth: CARD_SPECS below. The script emits:
  dataset/cards/C01.png ... C40.png
  dataset/cards_spec.json      (rendering parameters, for reproducibility)
  dataset/ground_truth.json    (field-level ground truth for evaluation)

Usage:
  python render_cards.py

All data is fictional (example.com, placeholder numbers) per the assignment
requirement to avoid real personal information.
"""

import json
import math
import os
import random
import sys

try:
    from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont
except ImportError as exc:  # pragma: no cover
    sys.exit("PIL/Pillow is required: pip install pillow (%s)" % exc)

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
CARDS_DIR = os.path.join(BASE_DIR, "cards")
os.makedirs(CARDS_DIR, exist_ok=True)


# ---------------------------------------------------------------------------
# Font resolution
# ---------------------------------------------------------------------------

_FONT_CANDIDATES = {
    "cjk": [
        r"C:\Windows\Fonts\msyh.ttc",          # Windows: Microsoft YaHei
        r"C:\Windows\Fonts\msyhbd.ttc",
        r"C:\Windows\Fonts\simhei.ttf",        # Windows: SimHei
        r"C:\Windows\Fonts\simsun.ttc",        # Windows: SimSun
        "/System/Library/Fonts/PingFang.ttc",  # macOS: PingFang SC
        "/System/Library/Fonts/Hiragino Sans GB.ttc",
        "/usr/share/fonts/truetype/wqy/wqy-microhei.ttc",  # Linux
    ],
    "latin": [
        r"C:\Windows\Fonts\arial.ttf",
        r"C:\Windows\Fonts\calibri.ttf",
        "/System/Library/Fonts/Supplemental/Arial.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    ],
}


def _first_existing(paths):
    for p in paths:
        if os.path.exists(p):
            return p
    return None


def load_font(kind, size):
    path = _first_existing(_FONT_CANDIDATES[kind])
    if path is None:
        raise RuntimeError("No usable font found for %s; install a CJK font." % kind)
    try:
        return ImageFont.truetype(path, size)
    except OSError:
        # TTC index fallback
        return ImageFont.truetype(path, size, index=0)


FONT_YH = "cjk"
FONT_ARIAL = "latin"


# ---------------------------------------------------------------------------
# Card definitions (40 fictional cards)
# ---------------------------------------------------------------------------

# quality: clean | blur | lowres | shadow | pattern | gradient | rotate | dim
# layout:  horizontal | vertical
CARD_SPECS = [
    # ---- 中文 (C01-C06) ----
    dict(id="C01", category="chinese", layout="horizontal", quality="clean", bg="#ffffff", accent="#1f4e79",
         font=FONT_YH,
         fields=dict(name="王建国", company="华诚科技", jobTitle="技术总监", mobile="+86-138-0000-1234", phone="", fax="",
                     email="wang.jianguo@huacheng-tech.example.com", website="www.huacheng-tech.example.com",
                     address="上海市浦东新区世纪大道1000号", department="研发中心", notes=""),
         gt_notes="标准中文横版名片"),
    dict(id="C02", category="chinese", layout="horizontal", quality="clean", bg="#f4f6f8", accent="#2e5e4e",
         font=FONT_YH,
         fields=dict(name="李芳", company="晨光信息", jobTitle="高级产品经理", mobile="", phone="021-5550-1234", fax="",
                     email="lifang@chenguang-info.example.com", website="", address="北京市朝阳区望京SOHO T3", department="产品部", notes=""),
         gt_notes="办公电话字段"),
    dict(id="C03", category="chinese", layout="horizontal", quality="clean", bg="#0f2a43", accent="#c9a86a",
         font=FONT_YH,
         fields=dict(name="张伟", company="蓝海资本", jobTitle="投资总监", mobile="+86-139-0000-5678", phone="", fax="",
                     email="zhang.wei@blueocean-capital.example.com", website="www.blueocean-capital.example.com",
                     address="", department="", notes="深色背景"),
         gt_notes="深色底名片，仅姓名公司职位与移动电话"),
    dict(id="C04", category="chinese", layout="horizontal", quality="clean", bg="#ffffff", accent="#b3541e",
         font=FONT_YH,
         fields=dict(name="刘敏", company="同芯半导体", jobTitle="研发工程师", mobile="+86-137-0000-9012", phone="0512-6666-7890", fax="",
                     email="liumin@tongxin-semi.example.com", website="", address="苏州市工业园区星湖街328号", department="芯片设计部", notes=""),
         gt_notes="移动与办公电话并存"),
    dict(id="C05", category="chinese", layout="horizontal", quality="clean", bg="#fdfaf3", accent="#8a5a2b",
         font=FONT_YH,
         fields=dict(name="陈静", company="云帆设计", jobTitle="品牌设计总监", mobile="+86-136-0000-3456", phone="", fax="",
                     email="chenjing@yunfan-design.example.com", website="www.yunfan-design.example.com",
                     address="", department="品牌部", notes=""),
         gt_notes="设计行业名片"),
    dict(id="C06", category="chinese", layout="horizontal", quality="clean", bg="#ffffff", accent="#1e7a8a",
         font=FONT_YH,
         fields=dict(name="赵磊", company="致远咨询", jobTitle="合伙人", mobile="+86-135-0000-7890", phone="020-8888-0000", fax="",
                     email="zhaolei@zhiyuan-consulting.example.com", website="", address="广州市天河区珠江新城华夏路30号", department="", notes=""),
         gt_notes="合伙人头衔"),
    # ---- 英文 (C07-C12) ----
    dict(id="C07", category="english", layout="horizontal", quality="clean", bg="#ffffff", accent="#234e8c",
         font=FONT_ARIAL,
         fields=dict(name="David Chen", company="Aurora Labs", jobTitle="Technical Director", mobile="+1-555-010-1234", phone="", fax="",
                     email="david.chen@auroralabs.example.com", website="www.auroralabs.example.com",
                     address="", department="", notes=""),
         gt_notes="标准英文横版名片"),
    dict(id="C08", category="english", layout="horizontal", quality="clean", bg="#f2f7f7", accent="#0f6b6b",
         font=FONT_ARIAL,
         fields=dict(name="Sarah Johnson", company="Bluepeak Systems", jobTitle="VP Engineering", mobile="+1-555-010-2345", phone="", fax="",
                     email="sarah.j@bluepeak.example.com", website="", address="Seattle, WA", department="", notes=""),
         gt_notes="无网址英文名片"),
    dict(id="C09", category="english", layout="horizontal", quality="clean", bg="#faf6ef", accent="#5c4a1f",
         font=FONT_ARIAL,
         fields=dict(name="Michael Brown", company="GreenField Ventures", jobTitle="Managing Partner", mobile="+44-20-7946-0000", phone="", fax="",
                     email="m.brown@gfv.example.com", website="gfv.example.com", address="London", department="", notes=""),
         gt_notes="无www前缀网址"),
    dict(id="C10", category="english", layout="horizontal", quality="clean", bg="#ffffff", accent="#3d3d5c",
         font=FONT_ARIAL,
         fields=dict(name="Emily Davis", company="Northwind Analytics", jobTitle="Data Scientist", mobile="+1-555-010-3456", phone="", fax="",
                     email="emily.davis@northwind.example.com", website="", address="100 Market Street, San Francisco", department="", notes=""),
         gt_notes="含地址英文名片"),
    dict(id="C11", category="english", layout="horizontal", quality="clean", bg="#efece8", accent="#6b4b3a",
         font=FONT_ARIAL,
         fields=dict(name="James Wilson", company="Silverline Studios", jobTitle="Creative Director", mobile="+44-20-7946-0001", phone="", fax="",
                     email="j.wilson@silverline.example.com", website="", address="", department="", notes=""),
         gt_notes="浅米色底"),
    dict(id="C12", category="english", layout="horizontal", quality="clean", bg="#ffffff", accent="#7a2e2e",
         font=FONT_ARIAL,
         fields=dict(name="Anna Schmidt", company="Harborline Foods", jobTitle="Head of Sales", mobile="", phone="+49-30-1234-5678", fax="",
                     email="anna.schmidt@harborline.example.com", website="", address="Hamburg", department="", notes=""),
         gt_notes="欧洲电话格式"),
    # ---- 中英双语 (C13-C17) ----
    dict(id="C13", category="bilingual", layout="horizontal", quality="clean", bg="#ffffff", accent="#1f4e79",
         font=FONT_YH,
         fields=dict(name="吴强 (Wu Qiang)", company="上海芯联微电子", jobTitle="总经理 General Manager", mobile="+86-138-0000-1111", phone="", fax="",
                     email="wuqiang@xinlian-micro.example.com", website="www.xinlian-micro.example.com",
                     address="上海市张江高科技园区", department="", notes=""),
         gt_notes="中英混排姓名与职位"),
    dict(id="C14", category="bilingual", layout="horizontal", quality="clean", bg="#f7f9fb", accent="#c0392b",
         font=FONT_YH,
         fields=dict(name="周琳 Zhou Lin", company="北京星河教育", jobTitle="市场总监 Marketing Director", mobile="+86-139-0000-2222", phone="", fax="",
                     email="zhoulin@starriver-edu.example.com", website="", address="", department="", notes=""),
         gt_notes="中英双语"),
    dict(id="C15", category="bilingual", layout="horizontal", quality="clean", bg="#0d1b2a", accent="#7fb2e5",
         font=FONT_YH,
         fields=dict(name="黄磊 Huang Lei", company="深圳创新科技", jobTitle="首席技术官 CTO", mobile="+86-137-0000-3333", phone="", fax="",
                     email="huanglei@innovtech.example.com", website="www.innovtech.example.com", address="", department="", notes=""),
         gt_notes="深色双语名片"),
    dict(id="C16", category="bilingual", layout="horizontal", quality="clean", bg="#ffffff", accent="#2e7d32",
         font=FONT_YH,
         fields=dict(name="孙悦 Sun Yue", company="杭州云栖数据", jobTitle="数据分析主管 Head of Data Analytics", mobile="+86-136-0000-4444", phone="", fax="",
                     email="sunyue@yunqidata.example.com", website="", address="杭州市西湖区文三路90号", department="", notes=""),
         gt_notes="双语长职位名"),
    dict(id="C17", category="bilingual", layout="horizontal", quality="clean", bg="#fbf5ec", accent="#9a5b1e",
         font=FONT_YH,
         fields=dict(name="何俊 He Jun", company="成都天府文创", jobTitle="内容总监 Content Director", mobile="+86-135-0000-5555", phone="", fax="",
                     email="hejun@tianfu-creative.example.com", website="", address="", department="", notes=""),
         gt_notes="双语"),
    # ---- 竖版/特殊 (C18-C20) ----
    dict(id="C18", category="vertical", layout="vertical", quality="clean", bg="#ffffff", accent="#2c3e50",
         font=FONT_YH,
         fields=dict(name="林佳蓉", company="高雄国际物流", jobTitle="物流总监", mobile="+886-2-0000-1234", phone="", fax="",
                     email="linjiarong@kaohsiung-logistics.example.com", website="", address="高雄市前镇区", department="", notes=""),
         gt_notes="竖版中文名片"),
    dict(id="C19", category="vertical", layout="vertical", quality="clean", bg="#fdfefe", accent="#b3541e",
         font=FONT_YH,
         fields=dict(name="高志远", company="新北食品", jobTitle="采购经理", mobile="+886-9-0000-5678", phone="", fax="",
                     email="gaozhiyuan@xinbei-foods.example.com", website="", address="", department="", notes=""),
         gt_notes="竖版中文名片，无网址"),
    dict(id="C20", category="vertical", layout="vertical", quality="clean", bg="#f5f0ea", accent="#5c3a1e",
         font=FONT_YH,
         fields=dict(name="陈伟豪", company="香港远航集团", jobTitle="副总裁", mobile="+852-0000-1234", phone="", fax="",
                     email="chenweihao@voyage-group.example.com", website="www.voyage-group.example.com", address="香港中环", department="", notes=""),
         gt_notes="竖版，繁体姓名用简体处理，标注待观察"),
    # ---- 多电话/多邮箱 (C21-C23) ----
    dict(id="C21", category="multi-phone", layout="horizontal", quality="clean", bg="#ffffff", accent="#37474f",
         font=FONT_YH,
         fields=dict(name="徐强", company="华中精密制造", jobTitle="销售总监", mobile="+86-138-0000-6666", phone="027-8888-1234", fax="027-8888-1235",
                     email="xuqiang@huazhong-precision.example.com", website="", address="武汉市东湖高新区", department="", notes=""),
         gt_notes="手机/办公/传真三号码，验证分类"),
    dict(id="C22", category="multi-phone", layout="horizontal", quality="clean", bg="#ffffff", accent="#00695c",
         font=FONT_YH,
         fields=dict(name="林悦", company="天工机器人", jobTitle="商务经理", mobile="+86-139-0000-7777", phone="", fax="",
                     email="linyue@tiangong-robot.example.com", email2="linyue.alt@tiangong-robot.example.com",
                     website="www.tiangong-robot.example.com", address="", department="", notes=""),
         gt_notes="卡片印有两个邮箱（第二个在备注），验证多邮箱处理"),
    dict(id="C23", category="multi-phone", layout="horizontal", quality="clean", bg="#102027", accent="#f2b705",
         font=FONT_YH,
         fields=dict(name="马超", company="环球贸易", jobTitle="总经理", mobile="+86-137-0000-8888", phone="010-6666-1111", fax="010-6666-1112",
                     email="machao@global-trade.example.com", website="www.global-trade.example.com", address="北京市东城区", department="", notes=""),
         gt_notes="多电话多邮箱+网址深色名片"),
    # ---- 缺字段 (C24-C26) ----
    dict(id="C24", category="missing-field", layout="horizontal", quality="clean", bg="#ffffff", accent="#3e6b5a",
         font=FONT_YH,
         fields=dict(name="罗敏", company="清源环境", jobTitle="运营总监", mobile="+86-136-0000-9999", phone="", fax="",
                     email="luomin@qingyuan-env.example.com", website="", address="", department="", notes=""),
         gt_notes="缺网址字段（T09 关键用例，不得编造）"),
    dict(id="C25", category="missing-field", layout="horizontal", quality="clean", bg="#f0f2f5", accent="#4a4a4a",
         font=FONT_YH,
         fields=dict(name="郭涛", company="恒安物业", jobTitle="项目经理", mobile="+86-135-0000-0001", phone="", fax="",
                     email="", website="", address="", department="", notes=""),
         gt_notes="只有姓名公司职位与移动电话"),
    dict(id="C26", category="missing-field", layout="horizontal", quality="clean", bg="#ffffff", accent="#8e4f9e",
         font=FONT_YH,
         fields=dict(name="郑洁", company="四方网络", jobTitle="UI设计师", mobile="", phone="", fax="",
                     email="zhengjie@sifang-web.example.com", website="", address="", department="", notes=""),
         gt_notes="只有邮箱，无电话无网址"),
    # ---- 低质量/复杂背景 (C27-C30) ----
    dict(id="C27", category="low-quality", layout="horizontal", quality="blur", bg="#ffffff", accent="#1f4e79",
         font=FONT_YH,
         fields=dict(name="唐芳", company="江南食品", jobTitle="总经理", mobile="+86-138-0000-1357", phone="", fax="",
                     email="tangfang@jiangnan-foods.example.com", website="", address="南京市鼓楼区", department="", notes=""),
         gt_notes="轻微模糊（对焦问题）"),
    dict(id="C28", category="low-quality", layout="horizontal", quality="shadow", bg="#ffffff", accent="#2c3e50",
         font=FONT_YH,
         fields=dict(name="韩冬", company="昆仑能源", jobTitle="区域经理", mobile="+86-139-0000-2468", phone="", fax="",
                     email="handong@kunlun-energy.example.com", website="", address="西安市高新区", department="", notes=""),
         gt_notes="卡片阴影（拍摄角度产生）"),
    dict(id="C29", category="complex-background", layout="horizontal", quality="pattern", bg="#fbf6ef", accent="#7a4a1e",
         font=FONT_YH,
         fields=dict(name="顾晓芸", company="华美装饰", jobTitle="设计总监", mobile="+86-136-0000-3579", phone="", fax="",
                     email="guxiaoyun@huamei-decor.example.com", website="", address="", department="", notes=""),
         gt_notes="花纹复杂背景"),
    dict(id="C30", category="complex-background", layout="horizontal", quality="gradient", bg="#123c63", accent="#e6b422",
         font=FONT_YH,
         fields=dict(name="叶建国", company="国泰机械", jobTitle="董事长", mobile="+86-137-0000-4680", phone="010-8888-0000", fax="",
                     email="yejianguo@guotai-machinery.example.com", website="", address="北京市丰台区", department="", notes=""),
         gt_notes="渐变底+大Logo图形，验证复杂背景"),
    # ---- W3 扩充 (C31-C40)：方向/旋转/低照度/双语竖版/最简缺字段 ----
    dict(id="C31", category="english", layout="vertical", quality="clean", bg="#ffffff", accent="#234e8c",
         font=FONT_ARIAL,
         fields=dict(name="Catherine Lee", company="Vertex Robotics", jobTitle="Chief Operating Officer", mobile="+1-555-010-9876", phone="", fax="",
                     email="catherine.lee@vertexrobotics.example.com", website="www.vertexrobotics.example.com",
                     address="", department="", notes=""),
         gt_notes="英文竖版名片（方向矫正用例）"),
    dict(id="C32", category="vertical", layout="vertical", quality="clean", bg="#f7f3ec", accent="#8a5a2b",
         font=FONT_YH,
         fields=dict(name="郑凯文", company="台北数位文创", jobTitle="创意总监", mobile="+886-2-0000-5678", phone="", fax="",
                     email="zhengkaiwen@taipei-digital.example.com", website="www.taipei-digital.example.com",
                     address="台北市信义区", department="", notes=""),
         gt_notes="竖版带网址（繁体名按简体渲染，标注待观察）"),
    dict(id="C33", category="english", layout="horizontal", quality="clean", bg="#1b2631", accent="#8fb3d9",
         font=FONT_ARIAL,
         fields=dict(name="Robert Kim", company="Helix Dynamics", jobTitle="Head of Engineering", mobile="+1-555-010-3457", phone="", fax="",
                     email="robert.kim@helixdyn.example.com", website="www.helixdyn.example.com",
                     address="Austin, TX", department="", notes=""),
         gt_notes="深色底英文名片（低对比检测）"),
    dict(id="C34", category="bilingual", layout="vertical", quality="clean", bg="#ffffff", accent="#1f4e79",
         font=FONT_YH,
         fields=dict(name="陈思远 Chen Siyuan", company="广州云图科技", jobTitle="产品副总裁 VP Product", mobile="+86-138-0000-1929", phone="", fax="",
                     email="chensiyuan@yuntu-tech.example.com", website="", address="广州市天河区", department="", notes=""),
         gt_notes="双语竖版（方向+混排）"),
    dict(id="C35", category="low-quality", layout="horizontal", quality="rotate", angle=4, bg="#ffffff", accent="#2e5e4e",
         font=FONT_YH,
         fields=dict(name="吴敏", company="瑞安保险", jobTitle="客户经理", mobile="+86-139-0000-2938", phone="", fax="",
                     email="wumin@ruian-insurance.example.com", website="", address="南京市建邺区", department="", notes=""),
         gt_notes="顺时针轻微旋转（T06 矫正用例）"),
    dict(id="C36", category="low-quality", layout="horizontal", quality="rotate", angle=-3, bg="#ffffff", accent="#3d3d5c",
         font=FONT_ARIAL,
         fields=dict(name="Olivia Turner", company="Brightpath Legal", jobTitle="Partner", mobile="+44-20-7946-0002", phone="", fax="",
                     email="olivia.turner@brightpath.example.com", website="www.brightpath.example.com",
                     address="London", department="", notes=""),
         gt_notes="逆时针轻微旋转（T06 矫正用例）"),
    dict(id="C37", category="low-quality", layout="horizontal", quality="lowres", bg="#ffffff", accent="#7a2e2e",
         font=FONT_ARIAL,
         fields=dict(name="Daniel Miller", company="Summit Financial", jobTitle="Financial Advisor", mobile="+1-555-010-6789", phone="", fax="",
                     email="daniel.miller@summitfin.example.com", website="www.summitfin.example.com",
                     address="Chicago, IL", department="", notes=""),
         gt_notes="低分辨率英文名片"),
    dict(id="C38", category="low-quality", layout="horizontal", quality="dim", bg="#f5f6f8", accent="#37474f",
         font=FONT_YH,
         fields=dict(name="冯晓峰", company="鼎信担保", jobTitle="风控总监", mobile="+86-136-0000-4856", phone="025-8888-5566", fax="",
                     email="fengxiaofeng@dingxin-guarantee.example.com", website="", address="", department="", notes=""),
         gt_notes="低照度弱光（对比度适应性）"),
    dict(id="C39", category="low-quality", layout="horizontal", quality="blur", bg="#ffffff", accent="#b3541e",
         font=FONT_YH,
         fields=dict(name="何雨桐", company="苏城医疗", jobTitle="运营经理", mobile="+86-135-0000-5867", phone="", fax="",
                     email="heyutong@shucheng-medical.example.com", website="", address="苏州市姑苏区", department="", notes=""),
         gt_notes="模糊中文（对焦问题变体）"),
    dict(id="C40", category="missing-field", layout="horizontal", quality="clean", bg="#f0f2f5", accent="#4a4a4a",
         font=FONT_YH,
         fields=dict(name="钱伟", company="金桥物流", jobTitle="调度主管", mobile="+86-135-0000-8080", phone="", fax="",
                     email="", website="", address="", department="", notes=""),
         gt_notes="仅有姓名公司职位与一个手机号（T09 强用例）"),
    # ---- 检测/矫正 (C41-C46)：名片置于桌面背景、四周留白，触发区域检测；C45 透视畸变、C46 边缘遮挡 ----
    dict(id="C41", category="detection", layout="horizontal", quality="clean", bg="#ffffff", accent="#1f4e79",
         font=FONT_YH, placed=True, placed_scale=0.70, placed_angle=0,
         fields=dict(name="王建国", company="华诚科技", jobTitle="技术总监", mobile="+86-138-0000-1234", phone="", fax="",
                     email="wang.jianguo@huacheng-tech.example.com", website="www.huacheng-tech.example.com",
                     address="上海市浦东新区世纪大道1000号", department="研发中心", notes=""),
         gt_notes="名片置于浅灰桌面背景，四周留白（区域检测用例）"),
    dict(id="C42", category="detection", layout="horizontal", quality="clean", bg="#ffffff", accent="#234e8c",
         font=FONT_ARIAL, placed=True, placed_scale=0.65, placed_angle=8,
         fields=dict(name="David Chen", company="Aurora Labs", jobTitle="Technical Director", mobile="+1-555-010-1234", phone="", fax="",
                     email="david.chen@auroralabs.example.com", website="www.auroralabs.example.com",
                     address="", department="", notes=""),
         gt_notes="倾斜名片置于背景（检测 + 透视矫正用例）"),
    dict(id="C43", category="detection", layout="horizontal", quality="clean", bg="#f4f6f8", accent="#2e5e4e",
         font=FONT_YH, placed=True, placed_scale=0.72, placed_angle=-5, placed_offset=(36, -22),
         fields=dict(name="李芳", company="晨光信息", jobTitle="高级产品经理", mobile="", phone="021-5550-1234", fax="",
                     email="lifang@chenguang-info.example.com", website="", address="北京市朝阳区望京SOHO T3", department="产品部", notes=""),
         gt_notes="偏移 + 逆时针旋转，置于背景（区域检测用例）"),
    dict(id="C44", category="detection", layout="horizontal", quality="clean", bg="#ffffff", accent="#2c3e50",
         font=FONT_YH, placed=True, placed_scale=0.60, placed_angle=12, placed_offset=(-40, 28),
         fields=dict(name="张伟", company="蓝海资本", jobTitle="投资总监", mobile="+86-139-0000-5678", phone="", fax="",
                     email="zhang.wei@blueocean-capital.example.com", website="www.blueocean-capital.example.com",
                     address="", department="", notes=""),
         gt_notes="小尺寸倾斜名片置于背景（区域检测用例）"),
    dict(id="C45", category="detection", layout="horizontal", quality="clean", bg="#ffffff", accent="#1f4e79",
         font=FONT_YH, placed=True, placed_scale=0.68, placed_deform="perspective",
         fields=dict(name="王建国", company="华诚科技", jobTitle="技术总监", mobile="+86-138-0000-1234", phone="", fax="",
                     email="wang.jianguo@huacheng-tech.example.com", website="www.huacheng-tech.example.com",
                     address="上海市浦东新区世纪大道1000号", department="研发中心", notes=""),
         gt_notes="透视畸变名片（斜拍模拟，检测 + 透视矫正用例）"),
    dict(id="C46", category="detection", layout="horizontal", quality="clean", bg="#ffffff", accent="#2c3e50",
         font=FONT_YH, placed=True, placed_scale=0.68, placed_deform="occluded",
         fields=dict(name="张伟", company="蓝海资本", jobTitle="投资总监", mobile="+86-139-0000-5678", phone="", fax="",
                     email="zhang.wei@blueocean-capital.example.com", website="www.blueocean-capital.example.com",
                     address="", department="", notes=""),
         gt_notes="卡片边缘被遮挡（检测失败回退用例）"),
]


# ---------------------------------------------------------------------------
# Rendering helpers
# ---------------------------------------------------------------------------

W, H = 720, 440


def _text_width(draw, text, font):
    bbox = draw.textbbox((0, 0), text, font=font)
    return bbox[2] - bbox[0]


def _fit_font(draw, text, font_path, size, max_width):
    font = load_font(font_path, size)
    while size > 10 and _text_width(draw, text, font) > max_width:
        size -= 2
        font = load_font(font_path, size)
    return font


def draw_logo(draw, cx, cy, r, accent, text, font_path):
    draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=accent)
    font = load_font(font_path, int(r * 0.9))
    tw = _text_width(draw, text, font)
    draw.text((cx - tw / 2, cy - r * 0.55), text, font=font, fill="#ffffff")


def render_horizontal(spec, draw, img, fonts):
    bg = spec["bg"]
    accent = spec["accent"]
    f = spec["fields"]
    draw.rectangle((0, 0, W, H), fill=bg)

    font_path = spec["font"]
    pad = 44

    # Company header
    cfont = _fit_font(draw, f["company"], font_path, 26, W - 220)
    draw.text((pad, 40), f["company"], font=cfont, fill=accent)

    # Logo placeholder (initials)
    initials = f["company"][:2] if f["company"] else "BC"
    draw_logo(draw, W - pad - 42, 62, 34, accent, initials, font_path)

    # Name
    nfont = _fit_font(draw, f["name"], font_path, 44, W - 2 * pad)
    draw.text((pad, 120), f["name"], font=nfont, fill="#1a1a1a")

    # Job title
    tfont = _fit_font(draw, f["jobTitle"], font_path, 26, W - 2 * pad)
    draw.text((pad, 190), f["jobTitle"], font=tfont, fill=accent)

    # Divider
    draw.line((pad, 240, W - pad, 240), fill=accent, width=2)

    # Contact lines
    lines = []
    if f.get("department"):
        lines.append(("部门", f["department"]))
    if f.get("mobile"):
        lines.append(("手机", f["mobile"]))
    if f.get("phone"):
        lines.append(("电话", f["phone"]))
    if f.get("fax"):
        lines.append(("传真", f["fax"]))
    if f.get("email"):
        lines.append(("邮箱", f["email"]))
    if f.get("email2"):
        lines.append(("邮箱2", f["email2"]))
    if f.get("website"):
        lines.append(("网址", f["website"]))
    if f.get("address"):
        lines.append(("地址", f["address"]))
    y = 272
    for label, value in lines:
        lfont = load_font(font_path, 22)
        lfont = _fit_font(draw, "%s %s" % (label, value), font_path, 22, W - 2 * pad)
        draw.text((pad, y), "%s  %s" % (label, value), font=lfont, fill="#333333")
        y += 36


def render_vertical(spec, draw, img, fonts):
    # Render horizontally then rotate 90 deg clockwise -> genuinely vertical card.
    tmp = Image.new("RGB", (W, H), "#ffffff")
    tdraw = ImageDraw.Draw(tmp)
    render_horizontal(spec, tdraw, tmp, fonts)
    return tmp.rotate(90, expand=True)


def apply_quality(spec, img):
    quality = spec.get("quality", "clean")
    if quality == "clean":
        return img
    if quality == "blur":
        return img.filter(ImageFilter.GaussianBlur(radius=1.8))
    if quality == "lowres":
        small = img.resize((img.width // 3, img.height // 3), Image.BILINEAR)
        return small.resize((img.width, img.height), Image.BICUBIC)
    if quality == "shadow":
        # Keep the exact card canvas; draw a soft desk-shadow behind the card
        # inside the same bounds so output size stays deterministic (720x440 / 440x720).
        shadow = Image.new("RGB", img.size, "#e3e3e3")
        ImageDraw.Draw(shadow).rectangle((14, 14, img.width - 2, img.height - 2), fill="#b0b0b0")
        shadow = shadow.filter(ImageFilter.GaussianBlur(radius=7))
        shadow.paste(img, (0, 0))
        return shadow
    if quality == "pattern":
        draw = ImageDraw.Draw(img)
        for i in range(-img.height, img.width, 26):
            draw.line((i, 0, i + img.height, img.height), fill=(0, 0, 0, 8), width=2)
        return img
    if quality == "gradient":
        top, bottom = spec["bg"], "#0a2440"
        def _blend(c1, c2, t):
            return tuple(int(a + (b - a) * t) for a, b in zip(c1, c2))
        top = tuple(int(top[i:i + 2], 16) for i in (1, 3, 5))
        bottom = tuple(int(bottom[i:i + 2], 16) for i in (1, 3, 5))
        grad = Image.new("RGB", (1, img.height))
        for y in range(img.height):
            grad.putpixel((0, y), _blend(top, bottom, y / img.height))
        grad = grad.resize((img.width, img.height))
        # composite content over gradient via alpha
        content = img.convert("RGBA")
        overlay = grad.convert("RGBA")
        return Image.blend(overlay, content, alpha=0.82).convert("RGB")
    if quality == "rotate":
        # Slight in-frame rotation (T06): rotate then center-crop back to the
        # exact canvas size so every output stays 720x440 / 440x720.
        angle = float(spec.get("angle", 3))
        rotated = img.rotate(angle, resample=Image.BICUBIC, expand=True)
        x = (rotated.width - img.width) // 2
        y = (rotated.height - img.height) // 2
        return rotated.crop((x, y, x + img.width, y + img.height))
    if quality == "dim":
        # Low-light / low-contrast card (deterministic brightness reduction).
        return ImageEnhance.Brightness(img).enhance(0.72)
    return img


def place_on_background(card, spec):
    """Place the card at a scaled, optionally-rotated offset on a neutral desk
    background, keeping the output canvas size unchanged (720x440). This gives
    Vision a real card boundary to detect (Feature 3 / T06)."""
    scale = float(spec.get("placed_scale", 0.68))
    angle = float(spec.get("placed_angle", 0))
    ox, oy = spec.get("placed_offset", (0, 0))
    bg = spec.get("placed_bg", "#d9d9d9")

    canvas = Image.new("RGB", card.size, bg)
    small = card.resize(
        (max(1, int(card.width * scale)), max(1, int(card.height * scale))),
        Image.BICUBIC,
    )
    deform = spec.get("placed_deform")
    if deform == "perspective":
        small = perspective_card(small)
    if angle:
        small = small.rotate(angle, resample=Image.BICUBIC, expand=True)
    x = (canvas.width - small.width) // 2 + int(ox)
    y = (canvas.height - small.height) // 2 + int(oy)
    canvas.paste(small, (x, y))
    if deform == "occluded":
        canvas = occlude_canvas(canvas)
    return canvas


def perspective_card(img):
    """轻微梯形透视（顶边略短、底边略宽），模拟斜拍透视畸变。"""
    w, h = img.size
    inset = int(w * 0.06)
    quad = (inset, 0, w - inset, 0, w, h, 0, h)
    return img.transform((w, h), Image.QUAD, quad, Image.BICUBIC)


def occlude_canvas(canvas):
    """在画布右下角画一个椭圆，遮挡卡片一角，验证检测失败时的回退。"""
    draw = ImageDraw.Draw(canvas)
    w, h = canvas.size
    r = int(min(w, h) * 0.16)
    cx, cy = int(w * 0.82), int(h * 0.78)
    draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill="#7a7a7a")
    return canvas


def render_card(spec):
    img = Image.new("RGB", (W, H), "#ffffff")
    draw = ImageDraw.Draw(img)
    if spec["layout"] == "vertical":
        img = render_vertical(spec, draw, img, None)
        draw = ImageDraw.Draw(img)
    else:
        render_horizontal(spec, draw, img, None)
    img = apply_quality(spec, img)
    if spec.get("placed"):
        img = place_on_background(img, spec)
    return img


# ---------------------------------------------------------------------------
# Ground truth emission
# ---------------------------------------------------------------------------

def build_ground_truth():
    cards = []
    for spec in CARD_SPECS:
        gt = {k: (v if v else "") for k, v in spec["fields"].items()}
        cards.append({
            "id": spec["id"],
            "category": spec["category"],
            "layout": spec["layout"],
            "ground_truth": gt,
            "notes": spec.get("gt_notes", ""),
        })
    return {
        "dataset_version": "v3",
        "generated": "2026-11-06",
        "count": len(cards),
        "description": "46 fictional business cards with field-level ground truth; "
                       "C41-C46 place cards on a desk background for region detection "
                       "(C45 perspective distortion, C46 edge occlusion). "
                       "All data is fictional (example.com domains, placeholder numbers).",
        "cards": cards,
    }


def main():
    gt = build_ground_truth()
    with open(os.path.join(BASE_DIR, "ground_truth.json"), "w", encoding="utf-8") as fh:
        json.dump(gt, fh, ensure_ascii=False, indent=2)

    spec_json = [{"id": s["id"], "category": s["category"], "layout": s["layout"],
                  "quality": s["quality"], "bg": s["bg"], "accent": s["accent"],
                  "font": "cjk" if s["font"] == FONT_YH else "latin",
                  "angle": s.get("angle"),
                  "placed": s.get("placed", False),
                  "placed_scale": s.get("placed_scale"),
                  "placed_angle": s.get("placed_angle"),
                  "placed_offset": list(s.get("placed_offset", (0, 0))),
                  "fields": s["fields"], "gt_notes": s.get("gt_notes", "")} for s in CARD_SPECS]
    with open(os.path.join(BASE_DIR, "cards_spec.json"), "w", encoding="utf-8") as fh:
        json.dump(spec_json, fh, ensure_ascii=False, indent=2)

    for spec in CARD_SPECS:
        img = render_card(spec)
        img.save(os.path.join(CARDS_DIR, spec["id"] + ".png"))
        print("rendered", spec["id"], img.size)

    print("OK: %d cards -> %s" % (len(CARD_SPECS), CARDS_DIR))
    print("OK: ground_truth.json + cards_spec.json")


if __name__ == "__main__":
    main()
