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

import { ComponentContent } from '@kit.ArkUI';
import TaskInfoApi from 'common/src/main/ets/database/tables/TaskInfoApi';
import { CommonConstants as Const, taskBaseInfoList, TaskInfo, PromptActionClass } from 'common';
import { getCustomTaskName, saveCustomTaskMeta } from 'common/src/main/ets/model/TaskBaseModel';

let gNextCustomTaskId: number = -1;

class CustomTaskDialogCb {
  onDone: () => void = () => {};
}

@Builder
export function addTaskBuilder() {
  AddTaskComponent();
}

@Component
export struct AddTaskComponent {
  @Consume('pathStack') pageStack: NavPathStack;
  @State taskList: TaskInfo[] = [];
  @State flag: boolean = false;

  async aboutToAppear(): Promise<void> {
    this.taskList = await TaskInfoApi.queryAllTaskInfo();
    let maxId = 6;
    for (const t of this.taskList) {
      if (t.taskId > maxId) maxId = t.taskId;
    }
    gNextCustomTaskId = maxId + 1;
    this.flag = true;
  }

  async refreshTaskList(): Promise<void> {
    this.taskList = await TaskInfoApi.queryAllTaskInfo();
    let maxId = 6;
    for (const t of this.taskList) {
      if (t.taskId > maxId) maxId = t.taskId;
    }
    gNextCustomTaskId = maxId + 1;
  }

  openCustomTaskDialog(): void {
    const cb = new CustomTaskDialogCb();
    cb.onDone = async () => {
      await this.refreshTaskList();
    };
    PromptActionClass.setContext(this.getUIContext());
    const node = new ComponentContent(this.getUIContext(), wrapBuilder(customTaskContentBuilder), cb);
    PromptActionClass.setContentNode(node);
    PromptActionClass.setOptions({ alignment: DialogAlignment.Center });
    PromptActionClass.openDialog();
  }

  build() {
    NavDestination() {
      if (this.flag) {
        Column({ space: $r('app.float.default_12') }) {
              ForEach(this.taskList, (item: TaskInfo) => {
                this.taskInfoBuilder(item)
              }, (item: TaskInfo) => JSON.stringify(item))

              // Custom task entry
              Row() {
                SymbolGlyph($r('sys.symbol.plus_circle'))
                  .fontColor([$r('sys.color.brand')])
                  .fontSize($r('app.float.default_24'))
                  .margin({ right: $r('app.float.default_8') })
                Text('添加自定义任务')
                  .fontColor($r('sys.color.brand'))
                  .fontSize($r('app.float.default_18'))
                Blank()
                SymbolGlyph($r('sys.symbol.chevron_right'))
                  .fontColor([$r('sys.color.icon_secondary')])
                  .fontSize($r('app.float.default_28'))
              }
              .width(Const.THOUSANDTH_1000)
              .height(Const.THOUSANDTH_80)
              .borderRadius($r('app.float.default_16'))
              .padding({ left: $r('app.float.default_12'), right: $r('app.float.default_12') })
              .backgroundColor($r('sys.color.background_primary'))
              .onClick(() => { this.openCustomTaskDialog(); })
            }
        .width(Const.THOUSANDTH_940)
        .margin($r('app.float.default_8'))
      }
    }
    .size({ width: Const.THOUSANDTH_1000, height: Const.THOUSANDTH_1000 })
    .backgroundColor($r('sys.color.background_secondary'))
    .title($r('app.string.add_task'))
    .padding({ top: $r('app.float.default_40'), left: $r('app.float.default_6'), right: $r('app.float.default_6') })
    .onShown(async () => {
      await this.refreshTaskList();
    })
  }

  @Builder
  taskInfoBuilder(item: TaskInfo) {
    Row() {
      Image(item.taskId < taskBaseInfoList.length ? taskBaseInfoList[item.taskId].icon : $r('app.media.ic_task_drink'))
        .width($r('app.float.default_24'))
        .height($r('app.float.default_24'))
        .objectFit(ImageFit.Contain)
        .margin({ right: $r('app.float.default_8') })
      Text(item.taskId < taskBaseInfoList.length ? taskBaseInfoList[item.taskId].name : (getCustomTaskName(item.taskId) || `任务${item.taskId}`))
        .fontColor($r(`sys.color.font_primary`))
        .fontSize($r('app.float.default_18'))
      Blank()
      Text($r('app.string.task_opened'))
        .fontColor($r(`sys.color.font_primary`))
        .fontSize($r('app.float.default_16'))
        .margin({ right: $r('app.float.default_8') })
        .visibility(item.isOpen ? Visibility.Visible : Visibility.Hidden)
      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontColor([$r('sys.color.icon_secondary')])
        .fontWeight(FontWeight.Normal)
        .fontSize($r('app.float.default_28'))
    }
    .width(Const.THOUSANDTH_1000)
    .height(Const.THOUSANDTH_80)
    .borderRadius($r('app.float.default_16'))
    .padding({ left: $r('app.float.default_12'), right: $r('app.float.default_12') })
    .backgroundColor($r('sys.color.background_primary'))
    .onClick(() => {
      this.pageStack.pushPath({ name: 'EditTaskComponent', param: item });
    })
  }
}

/* ======== Custom task creation dialog ======== */

@Builder
function customTaskContentBuilder(cb: CustomTaskDialogCb) {
  CustomTaskDialogContent({ onDoneCb: cb });
}

@Component
struct CustomTaskDialogContent {
  onDoneCb: CustomTaskDialogCb = new CustomTaskDialogCb();
  @State taskType: string = 'goal';
  @State taskName: string = '';
  @State targetTime: string = '08:00';
  @State unit: string = '次';
  @State step: string = '1';

  build() {
    Column({ space: $r('app.float.default_14') }) {
      Text('添加自定义任务')
        .fontSize($r('app.float.default_22'))
        .fontWeight(FontWeight.Bold)
        .margin({ top: $r('app.float.default_12') })

      Row() {
        Text('任务名称').fontSize($r('app.float.default_16')).width('30%')
        TextInput({ text: this.taskName, placeholder: '请输入任务名' })
          .layoutWeight(1)
          .onChange((v: string) => { this.taskName = v; })
      }

      Row() {
        Text('任务类型').fontSize($r('app.float.default_16')).width('30%')
        Row({ space: $r('app.float.default_12') }) {
          Radio({ value: 'goal', group: 'taskType' }).checked(this.taskType === 'goal')
            .onChange(() => { this.taskType = 'goal'; })
          Text('日常目标').fontSize($r('app.float.default_14'))
          Radio({ value: 'time', group: 'taskType' }).checked(this.taskType === 'time')
            .onChange(() => { this.taskType = 'time'; })
          Text('定点打卡').fontSize($r('app.float.default_14'))
        }
        .layoutWeight(1)
      }

      if (this.taskType !== 'time') {
        Row() {
          Text('单位').fontSize($r('app.float.default_16')).width('30%')
          TextInput({ text: this.unit, placeholder: '例如: 公里' })
            .layoutWeight(1)
            .onChange((v: string) => { this.unit = v; })
        }
        Row() {
          Text('每次增量').fontSize($r('app.float.default_16')).width('30%')
          TextInput({ text: this.step, placeholder: '例如: 1' })
            .type(InputType.Number)
            .layoutWeight(1)
            .onChange((v: string) => { this.step = v || '1'; })
        }
      }

      Row({ space: $r('app.float.default_24') }) {
        Text($r('app.string.cancel')).fontColor('#999').fontSize($r('app.float.default_18'))
          .onClick(() => { PromptActionClass.closeDialog(); })
        Text($r('app.string.confirm'))
          .fontColor($r('app.color.text_font_color')).fontSize($r('app.float.default_18'))
          .onClick(async () => {
            if (!this.taskName.trim()) {
              PromptActionClass.closeDialog();
              return;
            }
            const isTime = this.taskType === 'time';
            const taskId = gNextCustomTaskId++;
            if (taskId < Const.TASK_NUM) {
              const taskInfo = new TaskInfo(
                taskId, false, isTime ? this.targetTime : '1',
                '', false, false, '', '', '', -1
              );
              await TaskInfoApi.insert(taskInfo);
              await saveCustomTaskMeta(taskId, { name: this.taskName, isTime: isTime });
              this.onDoneCb.onDone();
            }
            PromptActionClass.closeDialog();
          })
      }
      .width(Const.THOUSANDTH_1000).justifyContent(FlexAlign.SpaceAround)
      .margin({ top: $r('app.float.default_8'), bottom: $r('app.float.default_8') })
    }
    .backgroundColor($r('sys.color.background_primary'))
    .borderRadius($r('app.float.default_32'))
    .padding($r('app.float.default_14'))
    .margin({ left: $r('app.float.default_18'), right: $r('app.float.default_18'), bottom: Const.THOUSANDTH_500 })
  }
}
