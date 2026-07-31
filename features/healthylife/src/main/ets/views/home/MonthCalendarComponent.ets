/*
 *
 *  * Copyright (c) 2025 Huawei Device Co., Ltd.
 *  * Licensed under the Apache License, Version 2.0 (the "License");
 *  * you may not use this file except in compliance with the License.
 *  * You may obtain a copy of the License at
 *  *
 *  *     http://www.apache.org/licenses/LICENSE-2.0
 *  *
 *  * Unless required by applicable law or agreed to in writing, software
 *  * distributed under the License is distributed on an "AS IS" BASIS,
 *  * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 *  * See the License for the specific language governing permissions and
 *  * limitations under the License.
 *
 */

import { CommonConstants as Const, convertDate2Str, DayInfo } from 'common';
import DayInfoApi from 'common/src/main/ets/database/tables/DayInfoApi';

const WEEKDAYS: Resource[] = [
  $r('app.string.week_shorthand_mon'),
  $r('app.string.week_shorthand_tue'),
  $r('app.string.week_shorthand_wed'),
  $r('app.string.week_shorthand_thu'),
  $r('app.string.week_shorthand_fri'),
  $r('app.string.week_shorthand_sat'),
  $r('app.string.week_shorthand_sun')
];

@Builder
export function monthCalendarBuilder() {
  MonthCalendarComponent();
}

@Component
export struct MonthCalendarComponent {
  @Consume('pathStack') pageStack: NavPathStack;
  @State year: number = new Date().getFullYear();
  @State month: number = new Date().getMonth() + 1;
  @State dayDataMap: Record<string, DayInfo> = {};
  @State today: string = convertDate2Str(new Date());

  async aboutToAppear(): Promise<void> {
    await this.loadMonthData();
  }

  async loadMonthData(): Promise<void> {
    const daysInMonth = new Date(this.year, this.month, 0).getDate();
    const map: Record<string, DayInfo> = {};
    for (let d = 1; d <= daysInMonth; d++) {
      const dateStr = `${this.year}${("0" + this.month).slice(-2)}${("0" + d).slice(-2)}`;
      let dayInfo = await DayInfoApi.queryByKey(dateStr);
      if (!dayInfo) {
        dayInfo = new DayInfo(dateStr, 0, 0);
      }
      map[dateStr] = dayInfo;
    }
    this.dayDataMap = map;
  }

  prevMonth(): void {
    if (this.month === 1) { this.year -= 1; this.month = 12; }
    else { this.month -= 1; }
    this.loadMonthData();
  }

  nextMonth(): void {
    if (this.month === 12) { this.year += 1; this.month = 1; }
    else { this.month += 1; }
    this.loadMonthData();
  }

  getDaysGrid(): DayInfo[] {
    const year = this.year;
    const month = this.month;
    const daysInMonth = new Date(year, month, 0).getDate();
    const firstDayOfWeek = new Date(year, month - 1, 1).getDay();
    const startOffset = firstDayOfWeek === 0 ? 6 : firstDayOfWeek - 1;

    const result: DayInfo[] = [];
    for (let i = 0; i < startOffset; i++) {
      result.push(new DayInfo('', 0, 0));
    }
    for (let d = 1; d <= daysInMonth; d++) {
      const dateStr = `${year}${("0" + month).slice(-2)}${("0" + d).slice(-2)}`;
      const info = this.dayDataMap[dateStr];
      result.push(info || new DayInfo(dateStr, 0, 0));
    }
    return result;
  }

  build() {
    NavDestination() {
      Column() {
        // Header row
        Row() {
          Text($r('app.string.cancel'))
            .fontSize($r('app.float.default_18'))
            .fontColor($r('sys.color.font_primary'))
            .onClick(() => { this.pageStack.pop(); })
          Blank()
          Text(`${this.year}年${this.month}月`)
            .fontSize($r('app.float.default_20'))
            .fontWeight(FontWeight.Bold)
          Blank()
          Row({ space: $r('app.float.default_16') }) {
            SymbolGlyph($r('sys.symbol.chevron_left'))
              .fontColor([$r('sys.color.font_primary')])
              .fontSize($r('app.float.default_24'))
              .onClick(() => { this.prevMonth(); })
            SymbolGlyph($r('sys.symbol.chevron_right'))
              .fontColor([$r('sys.color.font_primary')])
              .fontSize($r('app.float.default_24'))
              .onClick(() => { this.nextMonth(); })
          }
        }
        .width(Const.THOUSANDTH_940)
        .height($r('app.float.default_56'))
        .padding({ left: $r('app.float.default_12'), right: $r('app.float.default_12') })

        // Weekday header
        Row() {
          ForEach(WEEKDAYS, (day: Resource) => {
            Text(day)
              .fontSize($r('app.float.default_16'))
              .fontColor($r('sys.color.font_secondary'))
              .width(Const.PERCENTAGE_100_EXCEPT_7)
              .textAlign(TextAlign.Center)
          })
        }
        .width(Const.THOUSANDTH_940)
        .padding({ top: $r('app.float.default_12'), bottom: $r('app.float.default_6') })

        // Day grid
        Flex({ direction: FlexDirection.Row, wrap: FlexWrap.Wrap }) {
          ForEach(this.getDaysGrid(), (item: DayInfo) => {
            Column({ space: $r('app.float.default_4') }) {
              if (item.date !== '') {
                Text(`${parseInt(item.date.substring(6, 8))}`)
                  .fontSize($r('app.float.default_16'))
                  .fontWeight(item.date === this.today ? FontWeight.Bold : FontWeight.Normal)
                  .fontColor(item.date === this.today ? Color.White : $r('sys.color.font_primary'))
                  .width($r('app.float.default_28'))
                  .height($r('app.float.default_28'))
                  .borderRadius(Const.BORDER_RADIUS_PERCENT_50)
                  .backgroundColor(item.date === this.today ? '#2196F3' : Color.Transparent)
                  .textAlign(TextAlign.Center)
                Image(item.getProgressImg())
                  .width($r('app.float.default_32'))
                  .height($r('app.float.default_32'))
                  .objectFit(ImageFit.Contain)
                Text(item.targetTaskNum > 0 ? `${item.finTaskNum}/${item.targetTaskNum}` : ' ')
                  .fontSize($r('app.float.default_12'))
                  .fontColor($r('sys.color.font_secondary'))
                  .height($r('app.float.default_12'))
              }
            }
            .width(Const.PERCENTAGE_100_EXCEPT_7)
            .height($r('app.float.default_88'))
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
          })
        }
        .width(Const.THOUSANDTH_940)
      }
      .width(Const.THOUSANDTH_1000)
      .backgroundColor($r('sys.color.background_secondary'))
      .padding({ top: $r('app.float.default_8') })
    }
    .size({ width: Const.THOUSANDTH_1000, height: Const.THOUSANDTH_1000 })
    .hideTitleBar(true)
    .padding({ top: $r('app.float.default_40') })
    .backgroundColor($r('sys.color.background_secondary'))
  }
}
