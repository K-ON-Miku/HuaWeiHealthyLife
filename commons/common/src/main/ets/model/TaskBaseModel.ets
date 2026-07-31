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

import { CommonConstants as Const, PickerType } from '../constants/CommonConstants';
import { PreferencesUtils } from '../utils/PreferencesUtils';
import { JSON } from '@kit.ArkTS';

export class TaskBaseInfo {
  id: number;
  name: Resource;
  icon: Resource;
  dialog: Resource;
  unit: ResourceStr;
  step: number;
  limit: string;
  pickerType: PickerType;
  pickerRange: string[];

  constructor(id: number, name: Resource, icon: Resource, dialog: Resource, unit: ResourceStr, step: number,
    range: string, pickerType: PickerType, pickerRange: string[]) {
    this.id = id;
    this.name = name;
    this.icon = icon;
    this.dialog = dialog;
    this.unit = unit;
    this.step = step;
    this.limit = range;
    this.pickerType = pickerType;
    this.pickerRange = pickerRange;
  }
}

export const taskBaseInfoList: TaskBaseInfo[] = [
  new TaskBaseInfo(0, $r('app.string.task_getup'), $r('app.media.ic_task_getup'),
    $r('app.media.ic_dialog_getup'), '', 0, '06:00 - 09:00', PickerType.TIME, []),
  new TaskBaseInfo(1, $r('app.string.task_drink'), $r('app.media.ic_task_drink'),
    $r('app.media.ic_dialog_drink'), $r('app.string.unit_liter'), 0.5, '', PickerType.TEXT, Const.PICKER_RANGE_DRINK),
  new TaskBaseInfo(2, $r('app.string.task_apple'), $r('app.media.ic_task_apple'),
    $r('app.media.ic_dialog_apple'), $r('app.string.unit_number'), 1, '', PickerType.TEXT, Const.PICKER_RANGE_APPLE),
  new TaskBaseInfo(3, $r('app.string.task_smile'), $r('app.media.ic_task_smile'),
    $r('app.media.ic_dialog_smile'), $r('app.string.unit_times'), 1, '', PickerType.TEXT, Const.PICKER_RANGE_TIMES),
  new TaskBaseInfo(4, $r('app.string.task_brush'), $r('app.media.ic_task_brush'),
    $r('app.media.ic_dialog_brush'), $r('app.string.unit_times'), 1, '', PickerType.TEXT, Const.PICKER_RANGE_TIMES),
  new TaskBaseInfo(5, $r('app.string.task_sleep'), $r('app.media.ic_task_sleep'),
    $r('app.media.ic_dialog_sleep'), '', 0, '20:00 - 23:00', PickerType.TIME, []),
  new TaskBaseInfo(6, $r('app.string.task_run'), $r('app.media.ic_task_drink'),
    $r('app.media.ic_dialog_drink'), $r('app.string.unit_km'), 0.5, '', PickerType.TEXT, Const.PICKER_RANGE_DRINK)
]

const CUSTOM_META_KEY = 'customTaskMeta';
const gCustomNames: Map<number, string> = new Map();
const gCustomMetas: Map<number, CustomTaskMeta> = new Map();

export interface CustomTaskMeta {
  name: string;
  isTime: boolean;
}

/*
 * Initialize custom task name lookup from Preferences. Call at app startup.
 */
export async function initCustomTaskNames(): Promise<void> {
  const str = await PreferencesUtils.getPreference(CUSTOM_META_KEY);
  if (str && str !== 'default') {
    const map = JSON.parse(str) as Record<string, string>;
    const nameKeys = Object.keys(map).filter((k: string) => k.startsWith('name_'));
    for (const key of nameKeys) {
      const taskId = parseInt(key.substring(5));
      const name = map[key] as string;
      const isTime = map[`type_${taskId}`] === 'true';
      gCustomNames.set(taskId, name);
      gCustomMetas.set(taskId, { name, isTime });
    }
  }
}

export function getCustomTaskName(taskId: number): string {
  return gCustomNames.get(taskId) || '';
}

export function getCustomTaskMeta(taskId: number): CustomTaskMeta | undefined {
  return gCustomMetas.get(taskId);
}

export async function saveCustomTaskMeta(taskId: number, meta: CustomTaskMeta): Promise<void> {
  gCustomNames.set(taskId, meta.name);
  gCustomMetas.set(taskId, meta);
  const obj: Record<string, string> = {};
  gCustomMetas.forEach((v, k) => { obj[`name_${k}`] = v.name; });
  gCustomMetas.forEach((v, k) => { obj[`type_${k}`] = String(v.isTime); });
  await PreferencesUtils.putPreference(CUSTOM_META_KEY, JSON.stringify(obj));
}

/*
 * Get a full TaskBaseInfo for any task, including custom ones.
 */
export function getEffectiveTaskBaseInfo(taskId: number): TaskBaseInfo {
  if (taskId >= 0 && taskId < taskBaseInfoList.length) {
    return taskBaseInfoList[taskId];
  }
  const meta = gCustomMetas.get(taskId);
  if (meta && meta.isTime) {
    return new TaskBaseInfo(taskId, $r('app.string.no_task'), $r('app.media.ic_task_drink'), $r('app.media.ic_dialog_drink'),
      '', 0, '06:00 - 23:00', PickerType.TIME, []);
  }
  return new TaskBaseInfo(taskId, $r('app.string.no_task'), $r('app.media.ic_task_drink'), $r('app.media.ic_dialog_drink'),
    $r('app.string.unit_times'), 1, '', PickerType.TEXT, ['1', '2', '3', '4', '5']);
}