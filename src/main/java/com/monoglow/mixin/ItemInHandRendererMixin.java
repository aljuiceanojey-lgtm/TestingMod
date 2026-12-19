package com.monoglow.mixin;

import com.monoglow.MonoGlowConfig;

import net.minecraft.client.Minecraft;
import net.minecraft.client.renderer.ItemInHandRenderer;

import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

@Mixin(ItemInHandRenderer.class)
public abstract class ItemInHandRendererMixin {

    @Inject(
        method = "renderPlayerArm",
        at = @At("HEAD"),
        cancellable = true
    )
    private void monoglow$hidePlayerArm(
            CallbackInfo ci
    ) {

        MonoGlowConfig config =
                MonoGlowConfig.INSTANCE;

        if (!config.hideHands) {
            return;
        }

        Minecraft client =
                Minecraft.getInstance();

        if (client.player == null) {
            return;
        }

        boolean empty =
                client.player
                        .getMainHandItem()
                        .isEmpty();

        if (empty && config.showEmptyHand) {
            return;
        }

        ci.cancel();
    }

    @Inject(
        method = "renderMapHand",
        at = @At("HEAD"),
        cancellable = true
    )
    private void monoglow$hideMapHand(
            CallbackInfo ci
    ) {

        MonoGlowConfig config =
                MonoGlowConfig.INSTANCE;

        if (config.hideHands) {
            ci.cancel();
        }
    }
}
