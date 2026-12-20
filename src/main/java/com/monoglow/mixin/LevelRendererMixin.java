package com.monoglow.mixin;

import com.monoglow.rendering.StormCloudRenderer;

import com.monoglow.rendering.NightVisionRenderer;

import net.minecraft.client.renderer.LevelRenderer;

import org.spongepowered.asm.mixin.Mixin;

import org.spongepowered.asm.mixin.injection.At;

import org.spongepowered.asm.mixin.injection.Inject;

import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

@Mixin(LevelRenderer.class)
public abstract class LevelRendererMixin {

    @Inject(
        method = "renderLevel",
        at = @At("RETURN"),
        require = 0
    )
    private void monoglow$renderWorldEffects(
        CallbackInfo ci
    ) {

        NightVisionRenderer.render();

        StormCloudRenderer.render();
    }
}
