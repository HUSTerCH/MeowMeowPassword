// utils/VibratorUtil.ets
import { vibrator } from '@kit.SensorServiceKit';

export class VibratorUtil {
  static trigger(effectId: string): void {
    try {
      vibrator.startVibration({
        type: 'preset',
        effectId: effectId,
        count: 1
      }, {
        usage: 'touch' // 使用场景为触摸反馈
      }, (error) => {
        if (error) {
          console.error(`震动失败: ${error.code}`);
        }
      });
    } catch (err) {
      console.error('震动调用异常');
    }
  }

  static triggerSharp(): void {
    VibratorUtil.trigger("haptic.effect.sharp");
  }

  static triggerSoft(): void {
    VibratorUtil.trigger("haptic.effect.soft");
  }

  static triggerHard(): void {
    VibratorUtil.trigger("haptic.effect.hard");
  }


}