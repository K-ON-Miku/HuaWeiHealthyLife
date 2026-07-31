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

import { HomeStore, updateTaskList } from '../../viewmodel/HomeStore';
import TaskInfoApi from 'common/src/main/ets/database/tables/TaskInfoApi';
import { openTargetSettingCustomDialog } from '../dialog/TargetSettingDialog';
import DayTaskInfoApi from 'common/src/main/ets/database/tables/DayTaskInfoApi';
import { TargetSettingDialogParams } from '../../viewmodel/dialog/TargetSettingDialogParams';
import {
  CommonConstants as Const,
  PickerType,
  TaskBaseInfo,
  taskBaseInfoList,
  TaskInfo
} from 'common';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { ComponentContent, promptAction } from '@kit.ArkUI';
import { PromptActionClass } from 'common';
import { convertTime2Date } from 'common';
import { common } from '@kit.AbilityKit';
import { createReminderEvent, updateReminderEvent, deleteReminderEvent, requestCalendarPermissions } from 'common/src/main/ets/utils/CalendarUtils';
import { getCustomTaskName, getEffectiveTaskBaseInfo } from 'common/src/main/ets/model/TaskBaseModel';

const TAG: string = 'EditTaskComponent';

/* ---- Reminder time picker dialog params ---- */
class ReminderTimeParams {
  title: Resource = $r('app.string.reminder_start_time');
  selectedValue: string = '';
  startDate?: Date = undefined;
  endDate?: Date = undefined;
  onConfirm: (val: string) => void = () => {};
}

/* ---- Frequency picker params ---- */
class FreqPickerParams {
  selectedIndex: number = 0;
  onConfirm: (index: number) => void = () => {};
}

@Builder
export function editTaskBuilder(_name: string, param: TaskInfo) {
  EditTaskComponent({
    taskInfo: param,
    originalInfo: param.deepClone(),
    taskBaseInfo: getEffectiveTaskBaseInfo(param.taskId)
  });
}

@Extend(Text)
function targetValueStyle(isOpen: boolean, pickerType: PickerType) {
  .fontSize($r('app.float.default_16'))
  .fontColor((isOpen && pickerType !== PickerType.NONE) ? $r('sys.color.font_primary') : $r('sys.color.font_tertiary'))
  .padding({ right: $r('app.float.default_6') })
}

@Component
export struct EditTaskComponent {
  @Consume('pathStack') pageStack: NavPathStack;
  @Consume homeStore: HomeStore;
  @Provide taskInfo: TaskInfo = new TaskInfo(0, false, '', '', false, false, '', '', '', -1);
  @Provide taskBaseInfo: TaskBaseInfo = getEffectiveTaskBaseInfo(this.taskInfo.taskId);
  originalInfo: TaskInfo = this.taskInfo;
  private abilityContext = this.getUIContext()?.getHostContext() as common.UIAbilityContext;

  getFreqDisplay(): ResourceStr {
    const map: Record<string, Resource> = {
      '30min': $r('app.string.reminder_freq_30min'),
      '1h': $r('app.string.reminder_freq_1h'),
      '2h': $r('app.string.reminder_freq_2h'),
      '3h': $r('app.string.reminder_freq_3h')
    };
    return map[this.taskInfo.alertFrequency] || '';
  }

  async ensureReminderDefaults(): Promise<void> {
    // Default start: next whole hour from now
    if (!this.taskInfo.alertStartTime) {
      const now = new Date();
      const nextHour = (now.getHours() + 1) % 24;
      this.taskInfo.alertStartTime = `${("0" + nextHour).slice(-2)}:00`;
    }
    // Default end: 22:00, or 早睡 target time if 早睡 is open
    if (!this.taskInfo.alertEndTime) {
      const sleepTask = await TaskInfoApi.queryByKey(5);
      if (sleepTask && sleepTask.isOpen) {
        this.taskInfo.alertEndTime = sleepTask.targetValue || '22:00';
      } else {
        this.taskInfo.alertEndTime = '22:00';
      }
    }
    if (!this.taskInfo.alertFrequency) this.taskInfo.alertFrequency = '1h';
    // For 早睡 itself, override start time to 20:00
    if (this.taskInfo.taskId === 5) {
      if (!this.taskInfo.alertStartTime || this.taskInfo.alertStartTime === `${("0" + (new Date().getHours() + 1) % 24).slice(-2)}:00`) {
        this.taskInfo.alertStartTime = '20:00';
      }
    }
  }

  openTimePicker(title: Resource, current: string, onConfirm: (val: string) => void): void {
    const params = new ReminderTimeParams();
    params.title = title;
    params.selectedValue = current || '08:00';
    params.onConfirm = onConfirm;
    PromptActionClass.setContext(this.getUIContext());
    const node = new ComponentContent(this.getUIContext(), wrapBuilder(timePickerBuilder), params);
    PromptActionClass.setContentNode(node);
    PromptActionClass.setOptions({ alignment: DialogAlignment.Bottom, offset: { dx: 0, dy: -20 } });
    PromptActionClass.openDialog();
  }

  openFreqPicker(): void {
    const freqValues = Const.REMINDER_FREQ_OPTIONS;
    let idx = freqValues.indexOf(this.taskInfo.alertFrequency);
    if (idx < 0) idx = 1; // default to '1h'
    const params = new FreqPickerParams();
    params.selectedIndex = idx;
    params.onConfirm = (index: number) => {
      this.taskInfo.alertFrequency = freqValues[index];
    };
    PromptActionClass.setContext(this.getUIContext());
    const node = new ComponentContent(this.getUIContext(), wrapBuilder(freqPickerBuilder), params);
    PromptActionClass.setContentNode(node);
    PromptActionClass.setOptions({ alignment: DialogAlignment.Bottom, offset: { dx: 0, dy: -20 } });
    PromptActionClass.openDialog();
  }

  supportsReminder(): boolean {
    return this.taskInfo.taskId !== 0;
  }

  async handleReminderChange(): Promise<void> {
    hilog.info(0x0000, TAG, `handleReminderChange: taskId=${this.taskInfo.taskId}, isOpen=${this.taskInfo.isOpen}, isAlert=${this.taskInfo.isAlert}, eventId=${this.taskInfo.reminderId}, alertStart=${this.taskInfo.alertStartTime}`);
    // When task is closed, also turn off reminder.
    if (!this.taskInfo.isOpen && this.taskInfo.isAlert) {
      this.taskInfo.isAlert = false;
    }
    if (this.taskInfo.isOpen && this.taskInfo.isAlert) {
      const displayName = this.abilityContext.resourceManager.getStringSync(this.taskBaseInfo.name.id);
      if (this.taskInfo.reminderId === -1) {
        // Request calendar permissions before creating event.
        const permitted = await requestCalendarPermissions(this.abilityContext);
        if (!permitted) {
          promptAction.showToast({ message: '需要日历权限才能创建提醒', duration: 3000 });
          return;
        }
        let eventId = await createReminderEvent(this.taskInfo, this.taskBaseInfo, displayName);
        hilog.info(0x0000, TAG, `createReminderEvent result: eventId=${eventId}`);
        if (eventId !== -1) {
          this.taskInfo.reminderId = eventId;
          await TaskInfoApi.update(this.taskInfo.taskId, this.taskInfo);
        } else {
          promptAction.showToast({ message: '创建日历提醒失败，请检查日历权限是否已授权', duration: 3000 });
        }
      } else {
        await updateReminderEvent(this.taskInfo.reminderId, this.taskInfo, this.taskBaseInfo, displayName);
        hilog.info(0x0000, TAG, `event updated for eventId=${this.taskInfo.reminderId}`);
      }
    } else if (!this.taskInfo.isOpen && this.taskInfo.isAlert) {
      hilog.info(0x0000, TAG, `reminder flag set but task not open, deferring event creation`);
    } else if (this.taskInfo.reminderId !== -1) {
      hilog.info(0x0000, TAG, `deleting event: eventId=${this.taskInfo.reminderId}`);
      await deleteReminderEvent(this.taskInfo.reminderId);
      this.taskInfo.reminderId = -1;
    }
  }

  async deleteCustomTask(): Promise<void> {
    // Delete calendar event if any
    if (this.taskInfo.reminderId !== -1) {
      await deleteReminderEvent(this.taskInfo.reminderId);
    }
    await TaskInfoApi.delete(this.taskInfo.taskId);
    this.pageStack.pop();   // back to AddTask page
  }

  async finishTaskEdit() {
    // Always sync reminder state (creates/updates/deletes agent as needed).
    await this.handleReminderChange();

    if (this.originalInfo.isTaskEqual(this.taskInfo)) {
      this.pageStack.clear(true);
      return;
    }
    const statusUnchanged =
      (this.originalInfo.isOpen && this.taskInfo.isOpen) || (!this.originalInfo.isOpen && !this.taskInfo.isOpen);
    if (statusUnchanged) {
      await TaskInfoApi.update(this.taskInfo.taskId, this.taskInfo);
      if (this.originalInfo.isOpen) {
        await DayTaskInfoApi.queryKeyByDateAndTaskId(this.homeStore.currentDate, this.taskInfo.taskId)
          .then(async (key: number) => {
            await DayTaskInfoApi.update(key, this.taskInfo.convert2DayTask(this.homeStore.currentDate));
          })
      }
    } else {
      this.taskInfo.isOpen = this.originalInfo.isOpen;
      if (!this.originalInfo.isTaskEqual(this.taskInfo)) {
        await TaskInfoApi.update(this.taskInfo.taskId, this.taskInfo);
      }
      if (!this.taskInfo.isOpen) {
        await TaskInfoApi.openTask(this.homeStore.currentDate, this.taskInfo.taskId);
      } else {
        await TaskInfoApi.closeTask(this.homeStore.currentDate, this.taskInfo.taskId);
      }
    }
    await updateTaskList(this.homeStore);
    this.pageStack.clear(true);
  }

  build() {
    NavDestination() {
      Column({ space: $r('app.float.default_12') }) {
        // ---- Task name + Toggle ----
        Row() {
          Text(this.taskInfo.taskId < taskBaseInfoList.length ? this.taskBaseInfo.name : (getCustomTaskName(this.taskInfo.taskId) || `任务${this.taskInfo.taskId}`))
            .fontWeight(FontWeight.Medium).fontSize($r('app.float.default_18'))
          Toggle({ type: ToggleType.Switch, isOn: this.taskInfo.isOpen })
            .width($r('app.float.default_36')).height($r('app.float.default_20'))
            .onChange((isOn) => {
              this.taskInfo.isOpen = isOn;
              if (!isOn) this.taskInfo.isAlert = false;
            })
        }
        .width(Const.THOUSANDTH_940).justifyContent(FlexAlign.SpaceBetween)
        .backgroundColor($r('sys.color.background_primary')).height($r('app.float.default_56'))
        .borderRadius($r('app.float.default_16'))
        .padding({ left: $r('app.float.default_12'), right: $r('app.float.default_12') })

        // ---- Target setting ----
        Row() {
          Text($r('app.string.target_setting')).fontWeight(FontWeight.Medium).fontSize($r('app.float.default_18'))
          Blank()
          Text(this.taskInfo.targetValue).targetValueStyle(this.taskInfo.isOpen, this.taskBaseInfo.pickerType)
          if (this.taskBaseInfo.unit !== '') {
            Text(this.taskBaseInfo.unit).targetValueStyle(this.taskInfo.isOpen, this.taskBaseInfo.pickerType)
            Text($r('app.string.unit_pre_day')).targetValueStyle(this.taskInfo.isOpen, this.taskBaseInfo.pickerType)
          }
          SymbolGlyph($r('sys.symbol.chevron_right'))
            .fontColor([$r('sys.color.icon_secondary')]).fontSize($r('app.float.default_28'))
        }
        .width(Const.THOUSANDTH_940).height($r('app.float.default_56'))
        .borderRadius($r('app.float.default_16')).backgroundColor($r('sys.color.background_primary'))
        .justifyContent(FlexAlign.SpaceBetween)
        .padding({ left: $r('app.float.default_12'), right: $r('app.float.default_12') })
        .onClick(() => {
          if (this.taskInfo.isOpen && this.taskBaseInfo.pickerType !== PickerType.NONE) {
            let params = new TargetSettingDialogParams(this.taskInfo, this.taskBaseInfo);
            openTargetSettingCustomDialog(this.getUIContext(), params);
          }
        })

        // ---- Reminder toggle (all tasks except 早起) ----
        if (this.supportsReminder()) {
          Row() {
            Text($r('app.string.enable_reminder')).fontWeight(FontWeight.Medium).fontSize($r('app.float.default_18'))
            Blank()
            Toggle({ type: ToggleType.Switch, isOn: this.taskInfo.isAlert })
              .width($r('app.float.default_36')).height($r('app.float.default_20'))
              .onChange(async (isOn) => {
                this.taskInfo.isAlert = isOn;
                if (isOn) await this.ensureReminderDefaults();
              })
          }
          .width(Const.THOUSANDTH_940).justifyContent(FlexAlign.SpaceBetween)
          .backgroundColor($r('sys.color.background_primary')).height($r('app.float.default_56'))
          .borderRadius($r('app.float.default_16'))
          .padding({ left: $r('app.float.default_12'), right: $r('app.float.default_12') })
        }

        // ---- Reminder sub-fields (visible when isAlert && supportsReminder) ----
        if (this.supportsReminder() && this.taskInfo.isAlert) {
          // Start time
          Row() {
            Text($r('app.string.reminder_start_time')).fontWeight(FontWeight.Medium).fontSize($r('app.float.default_18'))
            Blank()
            Text(this.taskInfo.alertStartTime || '--').fontSize($r('app.float.default_16'))
              .fontColor($r('sys.color.font_secondary')).padding({ right: $r('app.float.default_6') })
            SymbolGlyph($r('sys.symbol.chevron_right'))
              .fontColor([$r('sys.color.icon_secondary')]).fontSize($r('app.float.default_28'))
          }
          .width(Const.THOUSANDTH_940).height($r('app.float.default_56'))
          .borderRadius($r('app.float.default_16')).backgroundColor($r('sys.color.background_primary'))
          .padding({ left: $r('app.float.default_12'), right: $r('app.float.default_12') })
          .onClick(() => {
            this.openTimePicker($r('app.string.reminder_start_time'), this.taskInfo.alertStartTime || '08:00',
              (val) => { this.taskInfo.alertStartTime = val; });
          })

          // Frequency
          Row() {
            Text($r('app.string.reminder_frequency')).fontWeight(FontWeight.Medium).fontSize($r('app.float.default_18'))
            Blank()
            Text(this.getFreqDisplay() || '--').fontSize($r('app.float.default_16'))
              .fontColor($r('sys.color.font_secondary')).padding({ right: $r('app.float.default_6') })
            SymbolGlyph($r('sys.symbol.chevron_right'))
              .fontColor([$r('sys.color.icon_secondary')]).fontSize($r('app.float.default_28'))
          }
          .width(Const.THOUSANDTH_940).height($r('app.float.default_56'))
          .borderRadius($r('app.float.default_16')).backgroundColor($r('sys.color.background_primary'))
          .padding({ left: $r('app.float.default_12'), right: $r('app.float.default_12') })
          .onClick(() => { this.openFreqPicker(); })

          // End time
          Row() {
            Text($r('app.string.reminder_end_time')).fontWeight(FontWeight.Medium).fontSize($r('app.float.default_18'))
            Blank()
            Text(this.taskInfo.alertEndTime || '--').fontSize($r('app.float.default_16'))
              .fontColor($r('sys.color.font_secondary')).padding({ right: $r('app.float.default_6') })
            SymbolGlyph($r('sys.symbol.chevron_right'))
              .fontColor([$r('sys.color.icon_secondary')]).fontSize($r('app.float.default_28'))
          }
          .width(Const.THOUSANDTH_940).height($r('app.float.default_56'))
          .borderRadius($r('app.float.default_16')).backgroundColor($r('sys.color.background_primary'))
          .padding({ left: $r('app.float.default_12'), right: $r('app.float.default_12') })
          .onClick(() => {
            this.openTimePicker($r('app.string.reminder_end_time'), this.taskInfo.alertEndTime || '22:00',
              (val) => { this.taskInfo.alertEndTime = val; });
          })
        }

        // ---- Complete button ----
        Button() {
          Text($r('app.string.complete')).fontSize($r('app.float.default_18'))
        }
        .buttonStyle(ButtonStyleMode.NORMAL)
        .width(Const.THOUSANDTH_940).height($r('app.float.default_40'))
        .backgroundColor($r('sys.color.button_background_color_transparent'))
        .position({ x: Const.THOUSANDTH_30, y: Const.THOUSANDTH_880 })
        .onClick(async () => { await this.finishTaskEdit(); })

        // ---- Delete button (custom tasks only) ----
        if (this.taskInfo.taskId >= 7) {
          Button() {
            Text('删除任务').fontSize($r('app.float.default_16')).fontColor('#E84747')
          }
          .buttonStyle(ButtonStyleMode.NORMAL)
          .width(Const.THOUSANDTH_940).height($r('app.float.default_36'))
          .backgroundColor($r('sys.color.background_primary'))
          .margin({ top: $r('app.float.default_6') })
          .onClick(async () => { await this.deleteCustomTask(); })
        }
      }
      .width(Const.THOUSANDTH_1000).justifyContent(FlexAlign.Center).margin($r('app.float.default_8'))
    }
    .size({ width: Const.THOUSANDTH_1000, height: Const.THOUSANDTH_1000 })
    .title($r('app.string.edit_task'))
    .padding({ top: $r('app.float.default_40'), left: $r('app.float.default_6'), right: $r('app.float.default_6') })
    .backgroundColor($r('sys.color.background_secondary'))
  }
}

/* ======== INLINE DIALOG BUILDERS ======== */

@Builder
function timePickerBuilder(params: ReminderTimeParams) {
  Column({ space: $r('app.float.default_12') }) {
    Text(params.title).fontSize($r('app.float.default_20')).fontWeight(FontWeight.Bold)
      .margin({ top: $r('app.float.default_12'), bottom: $r('app.float.default_8') })
    TimePicker({
      selected: convertTime2Date(params.selectedValue),
      format: TimePickerFormat.HOUR_MINUTE
    })
      .margin({ left: $r('app.float.default_24'), right: $r('app.float.default_24') })
      .useMilitaryTime(true)
      .onChange((value: TimePickerResult) => {
        if (value.hour != undefined && value.minute != undefined) {
          params.selectedValue = `${("0" + value.hour).slice(-2)}:${("0" + value.minute).slice(-2)}`;
        }
      })
    Row({ space: $r('app.float.default_24') }) {
      Text($r('app.string.cancel')).fontColor($r('app.color.text_font_color')).fontSize($r('app.float.default_20'))
        .onClick(() => { PromptActionClass.closeDialog(); })
      Text($r('app.string.confirm')).fontColor($r('app.color.text_font_color')).fontSize($r('app.float.default_20'))
        .onClick(() => { params.onConfirm(params.selectedValue); PromptActionClass.closeDialog(); })
    }
    .width(Const.THOUSANDTH_1000).justifyContent(FlexAlign.SpaceAround).margin({ top: $r('app.float.default_8') })
  }
  .backgroundColor($r('sys.color.background_primary'))
  .borderRadius($r('app.float.default_32'))
  .padding($r('app.float.default_12'))
  .margin({ left: $r('app.float.default_18'), right: $r('app.float.default_18'), bottom: Const.THOUSANDTH_500 })
}

@Builder
function freqPickerBuilder(params: FreqPickerParams) {
  Column({ space: $r('app.float.default_12') }) {
    Text($r('app.string.reminder_frequency')).fontSize($r('app.float.default_20')).fontWeight(FontWeight.Bold)
      .margin({ top: $r('app.float.default_12'), bottom: $r('app.float.default_8') })
    TextPicker({
      range: Const.REMINDER_FREQ_OPTIONS,
      selected: params.selectedIndex
    })
      .width(Const.THOUSANDTH_900)
      .onChange((_value: string | string[], index: number | number[]) => {
        params.selectedIndex = index as number;
      })
    Row({ space: $r('app.float.default_24') }) {
      Text($r('app.string.cancel')).fontColor($r('app.color.text_font_color')).fontSize($r('app.float.default_20'))
        .onClick(() => { PromptActionClass.closeDialog(); })
      Text($r('app.string.confirm')).fontColor($r('app.color.text_font_color')).fontSize($r('app.float.default_20'))
        .onClick(() => { params.onConfirm(params.selectedIndex); PromptActionClass.closeDialog(); })
    }
    .width(Const.THOUSANDTH_1000).justifyContent(FlexAlign.SpaceAround).margin({ top: $r('app.float.default_8') })
  }
  .backgroundColor($r('sys.color.background_primary'))
  .borderRadius($r('app.float.default_32'))
  .padding($r('app.float.default_12'))
  .margin({ left: $r('app.float.default_18'), right: $r('app.float.default_18'), bottom: Const.THOUSANDTH_500 })
}
