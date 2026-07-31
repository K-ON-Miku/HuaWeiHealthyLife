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

/*
 * achievement default information.
 */
export interface AchievementItem {
  type: 'streak' | 'task_complete' | 'overachievement';
  level: number;
  name: string;
  iconOn: Resource;
  iconOff: Resource;
  taskId?: number;
}

// Achievement category marker: first streak achievement index and count
export const STREAK_ACHIEVEMENT_COUNT = 6;

export const AchievementList: AchievementItem[] = [
  // 连续打卡成就 (index 0-5)
  {
    type: 'streak',
    level: 3,
    name: '3',
    iconOn: $r('app.media.ic_badge_3_on'),
    iconOff: $r('app.media.ic_badge_3_off')
  },
  {
    type: 'streak',
    level: 7,
    name: '7',
    iconOn: $r('app.media.ic_badge_7_on'),
    iconOff: $r('app.media.ic_badge_7_off')
  },
  {
    type: 'streak',
    level: 30,
    name: '30',
    iconOn: $r('app.media.ic_badge_30_on'),
    iconOff: $r('app.media.ic_badge_30_off')
  },
  {
    type: 'streak',
    level: 50,
    name: '50',
    iconOn: $r('app.media.ic_badge_50_on'),
    iconOff: $r('app.media.ic_badge_50_off')
  },
  {
    type: 'streak',
    level: 73,
    name: '73',
    iconOn: $r('app.media.ic_badge_73_on'),
    iconOff: $r('app.media.ic_badge_73_off')
  },
  {
    type: 'streak',
    level: 99,
    name: '99',
    iconOn: $r('app.media.ic_badge_99_on'),
    iconOff: $r('app.media.ic_badge_99_off')
  },
  // 单项任务达成奖章 (index 6-12): one per task, unlocked on first completion
  {
    type: 'task_complete',
    level: 0,
    name: '早起达成',
    iconOn: $r('app.media.ic_badge_3_on'),
    iconOff: $r('app.media.ic_badge_3_off'),
    taskId: 0
  },
  {
    type: 'task_complete',
    level: 1,
    name: '喝水达成',
    iconOn: $r('app.media.ic_badge_3_on'),
    iconOff: $r('app.media.ic_badge_3_off'),
    taskId: 1
  },
  {
    type: 'task_complete',
    level: 2,
    name: '吃苹果达成',
    iconOn: $r('app.media.ic_badge_3_on'),
    iconOff: $r('app.media.ic_badge_3_off'),
    taskId: 2
  },
  {
    type: 'task_complete',
    level: 3,
    name: '每日微笑达成',
    iconOn: $r('app.media.ic_badge_3_on'),
    iconOff: $r('app.media.ic_badge_3_off'),
    taskId: 3
  },
  {
    type: 'task_complete',
    level: 4,
    name: '每日刷牙达成',
    iconOn: $r('app.media.ic_badge_3_on'),
    iconOff: $r('app.media.ic_badge_3_off'),
    taskId: 4
  },
  {
    type: 'task_complete',
    level: 5,
    name: '早睡达成',
    iconOn: $r('app.media.ic_badge_3_on'),
    iconOff: $r('app.media.ic_badge_3_off'),
    taskId: 5
  },
  {
    type: 'task_complete',
    level: 6,
    name: '跑步达成',
    iconOn: $r('app.media.ic_badge_3_on'),
    iconOff: $r('app.media.ic_badge_3_off'),
    taskId: 6
  },
  // 单项超额达成奖章 — 每任务独立 (index 13-27): 喝水/吃苹果/微笑/刷牙/跑步 × 200%/300%/400%
  {
    type: 'overachievement', level: 200, name: '喝水·200%',
    iconOn: $r('app.media.ic_badge_7_on'), iconOff: $r('app.media.ic_badge_7_off'), taskId: 1
  },
  {
    type: 'overachievement', level: 300, name: '喝水·300%',
    iconOn: $r('app.media.ic_badge_30_on'), iconOff: $r('app.media.ic_badge_30_off'), taskId: 1
  },
  {
    type: 'overachievement', level: 400, name: '喝水·400%',
    iconOn: $r('app.media.ic_badge_50_on'), iconOff: $r('app.media.ic_badge_50_off'), taskId: 1
  },
  {
    type: 'overachievement', level: 200, name: '吃苹果·200%',
    iconOn: $r('app.media.ic_badge_7_on'), iconOff: $r('app.media.ic_badge_7_off'), taskId: 2
  },
  {
    type: 'overachievement', level: 300, name: '吃苹果·300%',
    iconOn: $r('app.media.ic_badge_30_on'), iconOff: $r('app.media.ic_badge_30_off'), taskId: 2
  },
  {
    type: 'overachievement', level: 400, name: '吃苹果·400%',
    iconOn: $r('app.media.ic_badge_50_on'), iconOff: $r('app.media.ic_badge_50_off'), taskId: 2
  },
  {
    type: 'overachievement', level: 200, name: '每日微笑·200%',
    iconOn: $r('app.media.ic_badge_7_on'), iconOff: $r('app.media.ic_badge_7_off'), taskId: 3
  },
  {
    type: 'overachievement', level: 300, name: '每日微笑·300%',
    iconOn: $r('app.media.ic_badge_30_on'), iconOff: $r('app.media.ic_badge_30_off'), taskId: 3
  },
  {
    type: 'overachievement', level: 400, name: '每日微笑·400%',
    iconOn: $r('app.media.ic_badge_50_on'), iconOff: $r('app.media.ic_badge_50_off'), taskId: 3
  },
  {
    type: 'overachievement', level: 200, name: '每日刷牙·200%',
    iconOn: $r('app.media.ic_badge_7_on'), iconOff: $r('app.media.ic_badge_7_off'), taskId: 4
  },
  {
    type: 'overachievement', level: 300, name: '每日刷牙·300%',
    iconOn: $r('app.media.ic_badge_30_on'), iconOff: $r('app.media.ic_badge_30_off'), taskId: 4
  },
  {
    type: 'overachievement', level: 400, name: '每日刷牙·400%',
    iconOn: $r('app.media.ic_badge_50_on'), iconOff: $r('app.media.ic_badge_50_off'), taskId: 4
  },
  {
    type: 'overachievement', level: 200, name: '跑步·200%',
    iconOn: $r('app.media.ic_badge_7_on'), iconOff: $r('app.media.ic_badge_7_off'), taskId: 6
  },
  {
    type: 'overachievement', level: 300, name: '跑步·300%',
    iconOn: $r('app.media.ic_badge_30_on'), iconOff: $r('app.media.ic_badge_30_off'), taskId: 6
  },
  {
    type: 'overachievement', level: 400, name: '跑步·400%',
    iconOn: $r('app.media.ic_badge_50_on'), iconOff: $r('app.media.ic_badge_50_off'), taskId: 6
  }
]

/*
 * Gets the current maximum number of consecutive days to complete a streak achievement.
 * @param { number } maxConsecutiveDays The maximum number of consecutive days completed before the achievement.
 * @returns { number } If an achievement is achieved, the achievement index is returned, otherwise -1 is returned.
 */
export function getAchievementDoneIndex(maxConsecutiveDays: number): number {
  for (let index = 0; index < STREAK_ACHIEVEMENT_COUNT; index++) {
    if (AchievementList[index].level === maxConsecutiveDays) {
      return index;
    }
  }
  return -1;
}