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

import { CommonConstants as Const } from 'common';
import { PreferencesUtils } from 'common/src/main/ets/utils/PreferencesUtils';
import { hilog } from '@kit.PerformanceAnalysisKit';

/*
 * Global user profile information storage.
 */
@Observed
export class ProfileStore {
  public avatar: string;
  public nickname: string;
  public gender: string;
  public birthDate: string;
  public height: string;
  public weight: string;

  constructor(avatar: string, nickname: string, gender: string, birthDate: string, height: string, weight: string) {
    this.avatar = avatar;
    this.nickname = nickname;
    this.gender = gender;
    this.birthDate = birthDate;
    this.height = height;
    this.weight = weight;
  }
}

/*
 * Initialize profile store from Preferences.
 * @returns { Promise<ProfileStore> } The initialized profile store.
 */
export async function initProfileStore(): Promise<ProfileStore> {
  const avatar = await getProfilePref(Const.PROFILE_AVATAR);
  const nickname = await getProfilePref(Const.PROFILE_NICKNAME);
  const gender = await getProfilePref(Const.PROFILE_GENDER);
  const birthDate = await getProfilePref(Const.PROFILE_BIRTH_DATE);
  const height = await getProfilePref(Const.PROFILE_HEIGHT);
  const weight = await getProfilePref(Const.PROFILE_WEIGHT);
  hilog.error(0x0000, 'ProfileStore', `init nick=${nickname} avatar=${avatar ? 'set' : 'empty'} gender=${gender} birth=${birthDate} h=${height} w=${weight}`);
  return new ProfileStore(avatar, nickname, gender, birthDate, height, weight);
}

/*
 * Read a profile preference value, returning empty string for missing keys.
 * @param { string } key The preference key.
 * @returns { Promise<string> } The preference value.
 */
async function getProfilePref(key: string): Promise<string> {
  const value = await PreferencesUtils.getPreference(key);
  return value === 'default' ? '' : value;
}
