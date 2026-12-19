package com.monoglow.mixin;

import com.monoglow.rendering.ItemOutlineRenderer;

import net.minecraft.client.renderer.GameRenderer;

import org.spongepowered.asm.mixin.Mixin;

import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;

import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

@Mixin(GameRenderer.class)
public abstract class GameRendererMixin {

    @Inject(
            method = "renderItemInHand",
            at = @At("RETURN"),
            require = 1
    )
    private void monoglow$renderOutline(
            CallbackInfo ci
    ) {

        ItemOutlineRenderer.render();
    }
}
