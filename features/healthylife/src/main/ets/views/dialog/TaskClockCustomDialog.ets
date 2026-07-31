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
import { updateTaskList } from '../../viewmodel/HomeStore';
import TaskInfoApi from 'common/src/main/ets/database/tables/TaskInfoApi';
import { updateAchievementStore, checkAndUnlockTaskAchievement } from '../../viewmodel/AchievementStore';
import { TaskInfoDialogParams } from '../../viewmodel/dialog/TaskInfoDialogParams';
import { CommonConstants as Const, PromptActionClass, taskBaseInfoList } from 'common';
import { getEffectiveTaskBaseInfo } from 'common/src/main/ets/model/TaskBaseModel';
import { deleteReminderEvent } from 'common/src/main/ets/utils/CalendarUtils';

export function openTaskClockCustomDialog(uIContext: UIContext, params: TaskInfoDialogParams): void {
  PromptActionClass.setContext(uIContext);
  let taskInfoDialogNode = new ComponentContent(uIContext, wrapBuilder(taskClockDialogBuilder), params);
  PromptActionClass.setContentNode(taskInfoDialogNode);
  PromptActionClass.openDialog();
}

@Builder
export function taskClockDialogBuilder(params: TaskInfoDialogParams) {
  Column() {
    Text(getEffectiveTaskBaseInfo(params.dayTaskInfo.taskId).name)
      .fontFamily(Const.HARMONY_HEI_TI_BOLD)
      .fontWeight(FontWeight.Bold)
      .fontColor($r(`sys.color.font_on_primary`))
      .fontSize($r('app.float.default_22'))
      .width(Const.THOUSANDTH_1000)
      .margin({
        left: $r('app.float.default_12')
      })
      .position({
        y: $r('app.float.default_267')
      });

    Button() {
      Text((params.dayTaskInfo.isDone && getEffectiveTaskBaseInfo(params.dayTaskInfo.taskId).step === 0) ? $r('app.string.was_done') : $r('app.string.clock_in'))
        .fontFamily(Const.HARMONY_HEI_TI)
        .fontWeight(FontWeight.Normal)
        .fontColor($r(`sys.color.font_on_primary`))
        .fontSize($r('app.float.default_20'))
        .height($r('app.float.default_42'));
    }
    .width($r('app.float.default_220'))
    .borderRadius($r('app.float.default_24'))
    .backgroundColor($r('app.color.task_clock_bg_color'))
    .onClick(async () => {
      await taskClock(params);
    });
  }
  .height($r('app.float.default_451'))
  .width($r('app.float.default_316'))
  .backgroundImage(getEffectiveTaskBaseInfo(params.dayTaskInfo.taskId).dialog, ImageRepeat.NoRepeat)
  .backgroundImageSize({
    width: Const.THOUSANDTH_1000,
    height: Const.THOUSANDTH_1000
  })
  .justifyContent(FlexAlign.End)
  .padding({
    bottom: $r('app.float.default_16'),
    left: $r('app.float.default_10')
  })
}

async function taskClock(params: TaskInfoDialogParams) {
  const step = getEffectiveTaskBaseInfo(params.dayTaskInfo.taskId).step;
  // Allow over-clocking for step-based tasks; one-shot tasks (step=0) can only clock once.
  const canClock = !params.dayTaskInfo.isDone || step > 0;
  if (canClock) {
    await TaskInfoApi.clockTask(params.dayTaskInfo.date, params.dayTaskInfo.taskId);
    await updateTaskList(params.homeStore);
  }
  PromptActionClass.closeDialog();

  // After the check-in is completed, determine whether all the tasks of the day are completed and update the achievement information.
  if (!params.dayTaskInfo.isDone) {
    await updateAchievementStore(params);
  }

  // Cancel reminder if task is now done (avoid reminding for completed tasks).
  if (canClock) {
    const taskInfo = await TaskInfoApi.queryByKey(params.dayTaskInfo.taskId);
    if (taskInfo) {
      // Cancel calendar reminder when the task is fully completed.
      if (taskInfo.isDone && taskInfo.reminderId !== -1) {
        await deleteReminderEvent(taskInfo.reminderId);
        taskInfo.reminderId = -1;
        await TaskInfoApi.update(taskInfo.taskId, taskInfo);
      }

      // Check single-task achievements
      const targetNum = Number(taskInfo.targetValue);
      let percentage: number;
      if (targetNum > 0) {
        // Numeric target (step-based tasks: drink, apple, smile, brush, run)
        const finNum = Number(taskInfo.finValue);
        percentage = Math.floor((finNum / targetNum) * 100);
      } else if (taskInfo.isDone) {
        // Time-based target (早起, 早睡): done = 100%
        percentage = 100;
      } else {
        percentage = 0;
      }
      if (percentage > 0) {
        await checkAndUnlockTaskAchievement(params.dayTaskInfo.taskId, percentage, step, params.uIContext);
      }
    }
  }
}