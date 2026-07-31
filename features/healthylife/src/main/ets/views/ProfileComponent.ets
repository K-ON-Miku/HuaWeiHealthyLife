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
import { CommonConstants as Const, convertDate2Str, convertStr2Date, PromptActionClass } from 'common';
import { PreferencesUtils } from 'common/src/main/ets/utils/PreferencesUtils';
import { ProfileStore } from '../viewmodel/ProfileStore';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { fileIo } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';

/* ---- Params for inline dialogs ---- */
class TextInputDialogParams {
  title: Resource = $r('app.string.profile_nickname');
  value: string = '';
  isNumber: boolean = false;
  onConfirm: (val: string) => void = () => {};
}

class GenderDialogParams {
  selected: string = '';
  onSelect: (val: string) => void = () => {};
}

/* ---- Route builder ---- */
@Builder
export function profileBuilder() {
  ProfileComponent();
}

/* ---- Main component ---- */
@Component
export struct ProfileComponent {
  @Consume('pathStack') pageStack: NavPathStack;
  @Consume profileStore: ProfileStore;
  @State localAvatar: string = '';
  @State localNickname: string = '';
  @State localGender: string = '';
  @State localBirthDate: string = '';
  @State localHeight: string = '';
  @State localWeight: string = '';
  private context = this.getUIContext()?.getHostContext() as common.UIAbilityContext;

  async aboutToAppear(): Promise<void> {
    this.localAvatar = this.profileStore.avatar;
    this.localNickname = this.profileStore.nickname;
    this.localGender = this.profileStore.gender;
    this.localBirthDate = this.profileStore.birthDate;
    this.localHeight = this.profileStore.height;
    this.localWeight = this.profileStore.weight;
  }

  /* ---- Photo picker ---- */
  async pickPhoto(): Promise<void> {
    try {
      const picker = new photoAccessHelper.PhotoViewPicker();
      const result = await picker.select({
        MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
        maxSelectNumber: 1
      });
      if (result.photoUris.length > 0) {
        const srcUri = result.photoUris[0];
        const dstPath = `${this.context.filesDir}/avatar.jpg`;
        const srcFile = fileIo.openSync(srcUri, fileIo.OpenMode.READ_ONLY);
        const dstFile = fileIo.openSync(dstPath, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY);
        const stat = fileIo.statSync(srcUri);
        const buf = new ArrayBuffer(stat.size);
        fileIo.readSync(srcFile.fd, buf);
        fileIo.writeSync(dstFile.fd, buf);
        fileIo.closeSync(srcFile.fd);
        fileIo.closeSync(dstFile.fd);
        this.localAvatar = `file://${dstPath}`;
      }
    } catch (_e) {
      // cancelled
    }
  }

  /* ---- Display helpers ---- */
  getGenderDisplay(): ResourceStr {
    switch (this.localGender) {
      case 'male': return $r('app.string.profile_gender_male');
      case 'female': return $r('app.string.profile_gender_female');
      case 'secret': return $r('app.string.profile_gender_secret');
      default: return '';
    }
  }

  getBirthDateDisplay(): string {
    if (!this.localBirthDate) return '';
    try {
      const d = convertStr2Date(this.localBirthDate);
      return `${d.getFullYear()}-${d.getMonth() + 1}-${d.getDate()}`;
    } catch (_e) {
      return this.localBirthDate;
    }
  }

  /* ---- Dialog openers ---- */
  openTextInput(title: Resource, current: string, isNumber: boolean, onConfirm: (val: string) => void): void {
    const params = new TextInputDialogParams();
    params.title = title;
    params.value = current;
    params.isNumber = isNumber;
    params.onConfirm = onConfirm;
    PromptActionClass.setContext(this.getUIContext());
    const node = new ComponentContent(this.getUIContext(), wrapBuilder(textInputDialogBuilder), params);
    PromptActionClass.setContentNode(node);
    PromptActionClass.setOptions({ alignment: DialogAlignment.Bottom, offset: { dx: 0, dy: -20 } });
    PromptActionClass.openDialog();
  }

  openGenderPicker(): void {
    const params = new GenderDialogParams();
    params.selected = this.localGender;
    params.onSelect = (val: string) => { this.localGender = val; };
    PromptActionClass.setContext(this.getUIContext());
    const node = new ComponentContent(this.getUIContext(), wrapBuilder(genderDialogBuilder), params);
    PromptActionClass.setContentNode(node);
    PromptActionClass.setOptions({ alignment: DialogAlignment.Bottom, offset: { dx: 0, dy: -20 } });
    PromptActionClass.openDialog();
  }

  /* ---- Save ---- */
  async saveProfile(): Promise<void> {
    hilog.error(0x0000, 'ProfileSave', `saving nick=${this.localNickname} avatar=${this.localAvatar ? 'set' : 'empty'}`);
    await PreferencesUtils.putPreference(Const.PROFILE_AVATAR, this.localAvatar);
    await PreferencesUtils.putPreference(Const.PROFILE_NICKNAME, this.localNickname);
    await PreferencesUtils.putPreference(Const.PROFILE_GENDER, this.localGender);
    await PreferencesUtils.putPreference(Const.PROFILE_BIRTH_DATE, this.localBirthDate);
    await PreferencesUtils.putPreference(Const.PROFILE_HEIGHT, this.localHeight);
    await PreferencesUtils.putPreference(Const.PROFILE_WEIGHT, this.localWeight);
    this.profileStore.avatar = this.localAvatar;
    this.profileStore.nickname = this.localNickname;
    this.profileStore.gender = this.localGender;
    this.profileStore.birthDate = this.localBirthDate;
    this.profileStore.height = this.localHeight;
    this.profileStore.weight = this.localWeight;
    this.pageStack.pop();
  }

  /* ---- Build ---- */
  build() {
    NavDestination() {
      Column({ space: $r('app.float.default_12') }) {
        // Avatar
        Row() {
          Text($r('app.string.profile_avatar'))
            .fontWeight(FontWeight.Medium).fontSize($r('app.float.default_18'))
          Blank()
          Image(this.localAvatar ? this.localAvatar : $r('app.media.person_crop_circle'))
            .width($r('app.float.default_36')).height($r('app.float.default_36'))
            .borderRadius(Const.BORDER_RADIUS_PERCENT_50).objectFit(ImageFit.Cover)
            .margin({ right: $r('app.float.default_6') })
          SymbolGlyph($r('sys.symbol.chevron_right'))
            .fontColor([$r('sys.color.icon_secondary')]).fontSize($r('app.float.default_28'))
        }
        .width(Const.THOUSANDTH_940).height($r('app.float.default_56'))
        .borderRadius($r('app.float.default_16')).backgroundColor($r('sys.color.background_primary'))
        .padding({ left: $r('app.float.default_12'), right: $r('app.float.default_12') })
        .onClick(() => { this.pickPhoto(); })

        // Nickname
        Row() {
          Text($r('app.string.profile_nickname')).fontWeight(FontWeight.Medium).fontSize($r('app.float.default_18'))
          Blank()
          Text(this.localNickname || '--').fontSize($r('app.float.default_16')).fontColor($r('sys.color.font_secondary'))
            .padding({ right: $r('app.float.default_6') })
          SymbolGlyph($r('sys.symbol.chevron_right'))
            .fontColor([$r('sys.color.icon_secondary')]).fontSize($r('app.float.default_28'))
        }
        .width(Const.THOUSANDTH_940).height($r('app.float.default_56'))
        .borderRadius($r('app.float.default_16')).backgroundColor($r('sys.color.background_primary'))
        .padding({ left: $r('app.float.default_12'), right: $r('app.float.default_12') })
        .onClick(() => { this.openTextInput($r('app.string.profile_nickname'), this.localNickname, false, (v) => { this.localNickname = v; }); })

        // Gender
        Row() {
          Text($r('app.string.profile_gender')).fontWeight(FontWeight.Medium).fontSize($r('app.float.default_18'))
          Blank()
          Text(this.getGenderDisplay() || '--').fontSize($r('app.float.default_16')).fontColor($r('sys.color.font_secondary'))
            .padding({ right: $r('app.float.default_6') })
          SymbolGlyph($r('sys.symbol.chevron_right'))
            .fontColor([$r('sys.color.icon_secondary')]).fontSize($r('app.float.default_28'))
        }
        .width(Const.THOUSANDTH_940).height($r('app.float.default_56'))
        .borderRadius($r('app.float.default_16')).backgroundColor($r('sys.color.background_primary'))
        .padding({ left: $r('app.float.default_12'), right: $r('app.float.default_12') })
        .onClick(() => { this.openGenderPicker(); })

        // Birth Date
        Row() {
          Text($r('app.string.profile_birth_date')).fontWeight(FontWeight.Medium).fontSize($r('app.float.default_18'))
          Blank()
          Text(this.getBirthDateDisplay() || '--').fontSize($r('app.float.default_16')).fontColor($r('sys.color.font_secondary'))
            .padding({ right: $r('app.float.default_6') })
          SymbolGlyph($r('sys.symbol.chevron_right'))
            .fontColor([$r('sys.color.icon_secondary')]).fontSize($r('app.float.default_28'))
        }
        .width(Const.THOUSANDTH_940).height($r('app.float.default_56'))
        .borderRadius($r('app.float.default_16')).backgroundColor($r('sys.color.background_primary'))
        .padding({ left: $r('app.float.default_12'), right: $r('app.float.default_12') })
        .onClick(() => {
          DatePickerDialog.show({
            start: new Date('1900-01-01'), end: new Date(),
            selected: this.localBirthDate ? convertStr2Date(this.localBirthDate) : new Date(),
            onDateAccept: (value: Date) => { this.localBirthDate = convertDate2Str(value); }
          });
        })

        // Height
        Row() {
          Text($r('app.string.profile_height')).fontWeight(FontWeight.Medium).fontSize($r('app.float.default_18'))
          Blank()
          Text(this.localHeight ? `${this.localHeight} cm` : '--').fontSize($r('app.float.default_16'))
            .fontColor($r('sys.color.font_secondary')).padding({ right: $r('app.float.default_6') })
          SymbolGlyph($r('sys.symbol.chevron_right'))
            .fontColor([$r('sys.color.icon_secondary')]).fontSize($r('app.float.default_28'))
        }
        .width(Const.THOUSANDTH_940).height($r('app.float.default_56'))
        .borderRadius($r('app.float.default_16')).backgroundColor($r('sys.color.background_primary'))
        .padding({ left: $r('app.float.default_12'), right: $r('app.float.default_12') })
        .onClick(() => { this.openTextInput($r('app.string.profile_height'), this.localHeight, true, (v) => { this.localHeight = v; }); })

        // Weight
        Row() {
          Text($r('app.string.profile_weight')).fontWeight(FontWeight.Medium).fontSize($r('app.float.default_18'))
          Blank()
          Text(this.localWeight ? `${this.localWeight} kg` : '--').fontSize($r('app.float.default_16'))
            .fontColor($r('sys.color.font_secondary')).padding({ right: $r('app.float.default_6') })
          SymbolGlyph($r('sys.symbol.chevron_right'))
            .fontColor([$r('sys.color.icon_secondary')]).fontSize($r('app.float.default_28'))
        }
        .width(Const.THOUSANDTH_940).height($r('app.float.default_56'))
        .borderRadius($r('app.float.default_16')).backgroundColor($r('sys.color.background_primary'))
        .padding({ left: $r('app.float.default_12'), right: $r('app.float.default_12') })
        .onClick(() => { this.openTextInput($r('app.string.profile_weight'), this.localWeight, true, (v) => { this.localWeight = v; }); })

        // Save Button
        Button() {
          Text($r('app.string.profile_save')).fontSize($r('app.float.default_18'))
        }
        .buttonStyle(ButtonStyleMode.NORMAL)
        .width(Const.THOUSANDTH_940).height($r('app.float.default_40'))
        .backgroundColor($r('sys.color.button_background_color_transparent'))
        .position({ x: Const.THOUSANDTH_30, y: Const.THOUSANDTH_880 })
        .onClick(async () => { await this.saveProfile(); })
      }
      .width(Const.THOUSANDTH_1000).justifyContent(FlexAlign.Center).margin($r('app.float.default_8'))
    }
    .size({ width: Const.THOUSANDTH_1000, height: Const.THOUSANDTH_1000 })
    .title($r('app.string.profile_edit_title'))
    .padding({ top: $r('app.float.default_40'), left: $r('app.float.default_6'), right: $r('app.float.default_6') })
    .backgroundColor($r('sys.color.background_secondary'))
  }
}

/* ======== DIALOG BUILDERS ======== */

@Builder
function textInputDialogBuilder(params: TextInputDialogParams) {
  Column({ space: $r('app.float.default_12') }) {
    Text(params.title).fontSize($r('app.float.default_20')).fontWeight(FontWeight.Bold)
      .margin({ top: $r('app.float.default_12'), bottom: $r('app.float.default_8') })
    TextInput({ text: params.value, placeholder: '--' })
      .type(params.isNumber ? InputType.Number : InputType.Normal)
      .width(Const.THOUSANDTH_900)
      .onChange((val: string) => { params.value = val; })
    Row({ space: $r('app.float.default_24') }) {
      Text($r('app.string.cancel')).fontColor($r('app.color.text_font_color')).fontSize($r('app.float.default_20'))
        .onClick(() => { PromptActionClass.closeDialog(); })
      Text($r('app.string.confirm')).fontColor($r('app.color.text_font_color')).fontSize($r('app.float.default_20'))
        .onClick(() => { params.onConfirm(params.value); PromptActionClass.closeDialog(); })
    }
    .width(Const.THOUSANDTH_1000).justifyContent(FlexAlign.SpaceAround).margin({ top: $r('app.float.default_8') })
  }
  .backgroundColor($r('sys.color.background_primary'))
  .borderRadius($r('app.float.default_32'))
  .padding($r('app.float.default_12'))
  .margin({ left: $r('app.float.default_18'), right: $r('app.float.default_18'), bottom: Const.THOUSANDTH_500 })
}

@Builder
function genderDialogBuilder(params: GenderDialogParams) {
  Column({ space: $r('app.float.default_12') }) {
    Text($r('app.string.profile_gender')).fontSize($r('app.float.default_20')).fontWeight(FontWeight.Bold)
      .margin({ top: $r('app.float.default_12'), bottom: $r('app.float.default_8') })
    Row() {
      Radio({ value: 'male', group: 'genderGroup' }).checked(params.selected === 'male')
        .onChange(() => { params.selected = 'male'; })
      Text($r('app.string.profile_gender_male')).fontSize($r('app.float.default_18')).margin({ left: $r('app.float.default_8') })
    }.width(Const.THOUSANDTH_900).justifyContent(FlexAlign.Start)
    Row() {
      Radio({ value: 'female', group: 'genderGroup' }).checked(params.selected === 'female')
        .onChange(() => { params.selected = 'female'; })
      Text($r('app.string.profile_gender_female')).fontSize($r('app.float.default_18')).margin({ left: $r('app.float.default_8') })
    }.width(Const.THOUSANDTH_900).justifyContent(FlexAlign.Start)
    Row() {
      Radio({ value: 'secret', group: 'genderGroup' }).checked(params.selected === 'secret')
        .onChange(() => { params.selected = 'secret'; })
      Text($r('app.string.profile_gender_secret')).fontSize($r('app.float.default_18')).margin({ left: $r('app.float.default_8') })
    }.width(Const.THOUSANDTH_900).justifyContent(FlexAlign.Start)
    Row({ space: $r('app.float.default_24') }) {
      Text($r('app.string.cancel')).fontColor($r('app.color.text_font_color')).fontSize($r('app.float.default_20'))
        .onClick(() => { PromptActionClass.closeDialog(); })
      Text($r('app.string.confirm')).fontColor($r('app.color.text_font_color')).fontSize($r('app.float.default_20'))
        .onClick(() => { params.onSelect(params.selected); PromptActionClass.closeDialog(); })
    }
    .width(Const.THOUSANDTH_1000).justifyContent(FlexAlign.SpaceAround).margin({ top: $r('app.float.default_8') })
  }
  .backgroundColor($r('sys.color.background_primary'))
  .borderRadius($r('app.float.default_32'))
  .padding($r('app.float.default_12'))
  .margin({ left: $r('app.float.default_18'), right: $r('app.float.default_18'), bottom: Const.THOUSANDTH_500 })
}
