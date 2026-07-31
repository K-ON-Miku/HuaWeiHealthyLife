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

import { calendarManager } from '@kit.CalendarKit';
import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { TaskInfo } from '../model/database/TaskInfo';
import { TaskBaseInfo } from '../model/TaskBaseModel';

const TAG: string = 'CalendarUtils';
const CALENDAR_NAME: string = 'HealthyLife';

let gCalendarMgr: calendarManager.CalendarManager | null = null;
let gCalendar: calendarManager.Calendar | null = null;

/*
 * Initialize the calendar account. Call once at app startup.
 */
export async function initCalendar(context: Context): Promise<void> {
  gCalendarMgr = calendarManager.getCalendarManager(context);
  hilog.info(0x0000, TAG, `CalendarManager initialized`);
}

/*
 * Lazily get or create the calendar account. Called before creating events.
 */
async function ensureCalendar(): Promise<boolean> {
  if (gCalendar) return true;
  if (!gCalendarMgr) {
    hilog.error(0x0000, TAG, `CalendarManager not initialized`);
    return false;
  }
  try {
    const account: calendarManager.CalendarAccount = {
      name: CALENDAR_NAME,
      type: calendarManager.CalendarType.LOCAL,
      displayName: CALENDAR_NAME
    };
    try {
      gCalendar = await gCalendarMgr.getCalendar(account);
      hilog.info(0x0000, TAG, `Found existing calendar`);
    } catch (_e) {
      gCalendar = await gCalendarMgr.createCalendar(account);
      if (gCalendar) {
        await gCalendar.setConfig({ enableReminder: true, color: '#4CAF50' });
      }
      hilog.info(0x0000, TAG, `Calendar created`);
    }
    return gCalendar !== null;
  } catch (err) {
    let e = err as BusinessError;
    hilog.error(0x0000, TAG, `ensureCalendar failed. Code: ${e.code}, message: ${e.message}`);
    return false;
  }
}

/*
 * Create a daily calendar event for the given task reminder.
 * Returns the event ID, or -1 on failure.
 */
export async function createReminderEvent(taskInfo: TaskInfo, taskBaseInfo: TaskBaseInfo, displayName: string): Promise<number> {
  if (!await ensureCalendar()) {
    hilog.error(0x0000, TAG, `Cannot access calendar`);
    return -1;
  }
  try {
    const timeStr = taskInfo.taskId === 0 ? taskInfo.targetValue : (taskInfo.alertStartTime || '08:00');
    const parts = timeStr.split(':');
    const hour = parseInt(parts[0]);
    const minute = parseInt(parts[1]);
    const now = new Date();
    const startDate = new Date(now.getFullYear(), now.getMonth(), now.getDate(), hour, minute);
    const title = `健康生活 - ${displayName}`;

    const event: calendarManager.Event = {
      title: title,
      type: calendarManager.EventType.NORMAL,
      startTime: startDate.getTime(),
      endTime: startDate.getTime() + 60 * 1000,  // 1 minute duration
      reminderTime: [0],  // remind at start time exactly
      recurrenceRule: {
        recurrenceFrequency: calendarManager.RecurrenceFrequency.DAILY,
        interval: 1,
        count: 365  // repeat for a year
      }
    };

    const eventId = await gCalendar!.addEvent(event);
    hilog.info(0x0000, TAG, `Created event ${eventId} for taskId=${taskInfo.taskId} at ${timeStr}`);
    return eventId;
  } catch (err) {
    let e = err as BusinessError;
    hilog.error(0x0000, TAG, `createReminderEvent failed. Code: ${e.code}, message: ${e.message}`);
    return -1;
  }
}

/*
 * Update an existing calendar event.
 */
export async function updateReminderEvent(eventId: number, taskInfo: TaskInfo, taskBaseInfo: TaskBaseInfo, displayName: string): Promise<void> {
  if (eventId <= 0 || !await ensureCalendar()) return;
  try {
    const timeStr = taskInfo.taskId === 0 ? taskInfo.targetValue : (taskInfo.alertStartTime || '08:00');
    const parts = timeStr.split(':');
    const hour = parseInt(parts[0]);
    const minute = parseInt(parts[1]);
    const now = new Date();
    const startDate = new Date(now.getFullYear(), now.getMonth(), now.getDate(), hour, minute);
    const title = `健康生活 - ${displayName}`;

    const event: calendarManager.Event = {
      id: eventId,
      title: title,
      type: calendarManager.EventType.NORMAL,
      startTime: startDate.getTime(),
      endTime: startDate.getTime() + 60 * 1000,
      reminderTime: [0],
      recurrenceRule: {
        recurrenceFrequency: calendarManager.RecurrenceFrequency.DAILY,
        interval: 1,
        count: 365
      }
    };
    await gCalendar!.updateEvent(event);
    hilog.info(0x0000, TAG, `Updated event ${eventId} for taskId=${taskInfo.taskId}`);
  } catch (err) {
    let e = err as BusinessError;
    hilog.error(0x0000, TAG, `updateReminderEvent failed. Code: ${e.code}, message: ${e.message}`);
  }
}

/*
 * Delete a calendar event.
 */
export async function deleteReminderEvent(eventId: number): Promise<void> {
  if (eventId <= 0 || !await ensureCalendar()) return;
  try {
    await gCalendar!.deleteEvent(eventId);
    hilog.info(0x0000, TAG, `Deleted event ${eventId}`);
  } catch (err) {
    let e = err as BusinessError;
    hilog.error(0x0000, TAG, `deleteReminderEvent failed. Code: ${e.code}, message: ${e.message}`);
  }
}

/*
 * Request calendar read/write permissions from the user.
 * Returns true if permissions are already granted or newly granted.
 */
export async function requestCalendarPermissions(context: common.UIAbilityContext): Promise<boolean> {
  try {
    const atManager = abilityAccessCtrl.createAtManager();
    const permissions: Array<Permissions> = ['ohos.permission.READ_CALENDAR', 'ohos.permission.WRITE_CALENDAR'];
    const result = await atManager.requestPermissionsFromUser(context, permissions);
    hilog.info(0x0000, TAG, `Calendar permissions authResults: ${JSON.stringify(result.authResults)}`);
    return result.authResults.every((r: number) => r === 0);
  } catch (err) {
    let e = err as BusinessError;
    hilog.error(0x0000, TAG, `requestCalendarPermissions failed. Code: ${e.code}, message: ${e.message}`);
    return false;
  }
}

