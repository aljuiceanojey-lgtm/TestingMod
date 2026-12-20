package com.monoglow.rendering;

import com.monoglow.MonoGlowClient;
import com.monoglow.MonoGlowConfig;

import com.mojang.blaze3d.opengl.GlTexture;
import com.mojang.blaze3d.pipeline.RenderTarget;

import net.minecraft.client.Minecraft;
import net.minecraft.world.level.Level;

import org.lwjgl.BufferUtils;

import java.nio.ByteBuffer;
import java.util.Random;

import static org.lwjgl.opengl.GL33C.*;

public final class StormCloudRenderer {

    private static MonoGlowShader volumeShader;
    private static MonoGlowShader compositeShader;

    private static int volumeFramebuffer;
    private static int outputFramebuffer;

    private static int cloudTexture;
    private static int noiseTexture;

    private static int vertexArray;

    private static int linearSampler;
    private static int depthSampler;
    private static int noiseSampler;

    private static int bufferWidth;
    private static int bufferHeight;

    private static boolean initialized;
    private static boolean failed;

    private static final int NOISE_SIZE = 32;

    private static final long START_TIME =
        System.nanoTime();

    private static final int[] VIEWPORT =
        new int[4];

    private StormCloudRenderer() {
    }

    // =====================================
    // INITIALIZATION
    // =====================================

    private static void initialize()
        throws Exception {

        volumeShader = new MonoGlowShader(
            "item_outline.vsh",
            "storm_clouds.fsh"
        );

        compositeShader = new MonoGlowShader(
            "item_outline.vsh",
            "storm_composite.fsh"
        );

        volumeFramebuffer = glGenFramebuffers();

        outputFramebuffer = glGenFramebuffers();

        vertexArray = glGenVertexArrays();

        cloudTexture = glGenTextures();

        noiseTexture = glGenTextures();

        linearSampler = glGenSamplers();

        depthSampler = glGenSamplers();

        noiseSampler = glGenSamplers();

        configureSamplers();

        generateNoiseTexture();

        initialized = true;

        MonoGlowClient.LOGGER.info(
            "Volumetric Storm Clouds V4 initialized."
        );
    }

    // =====================================
    // SAMPLERS
    // =====================================

    private static void configureSamplers() {

        glSamplerParameteri(
            linearSampler,
            GL_TEXTURE_MIN_FILTER,
            GL_LINEAR
        );

        glSamplerParameteri(
            linearSampler,
            GL_TEXTURE_MAG_FILTER,
            GL_LINEAR
        );

        glSamplerParameteri(
            linearSampler,
            GL_TEXTURE_WRAP_S,
            GL_CLAMP_TO_EDGE
        );

        glSamplerParameteri(
            linearSampler,
            GL_TEXTURE_WRAP_T,
            GL_CLAMP_TO_EDGE
        );

        glSamplerParameteri(
            depthSampler,
            GL_TEXTURE_MIN_FILTER,
            GL_NEAREST
        );

        glSamplerParameteri(
            depthSampler,
            GL_TEXTURE_MAG_FILTER,
            GL_NEAREST
        );

        glSamplerParameteri(
            depthSampler,
            GL_TEXTURE_COMPARE_MODE,
            GL_NONE
        );

        glSamplerParameteri(
            noiseSampler,
            GL_TEXTURE_MIN_FILTER,
            GL_LINEAR
        );

        glSamplerParameteri(
            noiseSampler,
            GL_TEXTURE_MAG_FILTER,
            GL_LINEAR
        );

        glSamplerParameteri(
            noiseSampler,
            GL_TEXTURE_WRAP_S,
            GL_REPEAT
        );

        glSamplerParameteri(
            noiseSampler,
            GL_TEXTURE_WRAP_T,
            GL_REPEAT
        );

        glSamplerParameteri(
            noiseSampler,
            GL_TEXTURE_WRAP_R,
            GL_REPEAT
        );
    }

    // =====================================
    // GENERATE REAL 3D NOISE TEXTURE
    // =====================================

    private static void generateNoiseTexture() {

        int size =
            NOISE_SIZE * NOISE_SIZE * NOISE_SIZE;

        ByteBuffer data =
            BufferUtils.createByteBuffer(size);

        Random random =
            new Random(741852963L);

        for (int i = 0; i < size; i++) {

            data.put(
                (byte) random.nextInt(256)
            );
        }

        data.flip();

        glBindTexture(
            GL_TEXTURE_3D,
            noiseTexture
        );

        glTexImage3D(
            GL_TEXTURE_3D,
            0,
            GL_R8,
            NOISE_SIZE,
            NOISE_SIZE,
            NOISE_SIZE,
            0,
            GL_RED,
            GL_UNSIGNED_BYTE,
            data
        );

        glTexParameteri(
            GL_TEXTURE_3D,
            GL_TEXTURE_MIN_FILTER,
            GL_LINEAR
        );

        glTexParameteri(
            GL_TEXTURE_3D,
            GL_TEXTURE_MAG_FILTER,
            GL_LINEAR
        );

        glTexParameteri(
            GL_TEXTURE_3D,
            GL_TEXTURE_WRAP_S,
            GL_REPEAT
        );

        glTexParameteri(
            GL_TEXTURE_3D,
            GL_TEXTURE_WRAP_T,
            GL_REPEAT
        );

        glTexParameteri(
            GL_TEXTURE_3D,
            GL_TEXTURE_WRAP_R,
            GL_REPEAT
        );

        glBindTexture(
            GL_TEXTURE_3D,
            0
        );
    }

    // =====================================
    // LOW RESOLUTION FRAMEBUFFER
    // =====================================

    private static void resizeBuffer(
        int width,
        int height
    ) {

        if (bufferWidth == width &&
            bufferHeight == height) {

            return;
        }

        glBindTexture(
            GL_TEXTURE_2D,
            cloudTexture
        );

        glTexImage2D(
            GL_TEXTURE_2D,
            0,
            GL_RGBA8,
            width,
            height,
            0,
            GL_RGBA,
            GL_UNSIGNED_BYTE,
            (ByteBuffer) null
        );

        glTexParameteri(
            GL_TEXTURE_2D,
            GL_TEXTURE_MIN_FILTER,
            GL_LINEAR
        );

        glTexParameteri(
            GL_TEXTURE_2D,
            GL_TEXTURE_MAG_FILTER,
            GL_LINEAR
        );

        glBindFramebuffer(
            GL_DRAW_FRAMEBUFFER,
            volumeFramebuffer
        );

        glFramebufferTexture2D(
            GL_DRAW_FRAMEBUFFER,
            GL_COLOR_ATTACHMENT0,
            GL_TEXTURE_2D,
            cloudTexture,
            0
        );

        glDrawBuffer(
            GL_COLOR_ATTACHMENT0
        );

        if (glCheckFramebufferStatus(
            GL_DRAW_FRAMEBUFFER
        ) != GL_FRAMEBUFFER_COMPLETE) {

            throw new IllegalStateException(
                "Volumetric cloud framebuffer incomplete."
            );
        }

        bufferWidth = width;
        bufferHeight = height;

        MonoGlowClient.LOGGER.info(
            "Storm cloud buffer: {} x {}",
            width,
            height
        );
    }

    // =====================================
    // MAIN ENTRY
    // =====================================

    public static void render() {

        if (failed) {
            return;
        }

        MonoGlowConfig config =
            MonoGlowConfig.INSTANCE;

        if (!config.stormClouds) {
            return;
        }

        Minecraft mc =
            Minecraft.getInstance();

        if (mc.player == null ||
            mc.level == null) {

            return;
        }

        if (!mc.level.dimension().equals(
            Level.OVERWORLD
        )) {

            return;
        }

        try {

            RenderTarget target =
                mc.getMainRenderTarget();

            if (!(target.getColorTexture()
                instanceof GlTexture color)) {

                return;
            }

            if (!(target.getDepthTexture()
                instanceof GlTexture depth)) {

                return;
            }

            if (target.width <= 0 ||
                target.height <= 0) {

                return;
            }

            draw(
                mc,
                config,
                color.glId(),
                depth.glId(),
                target.width,
                target.height
            );

        } catch (Exception | LinkageError error) {

            failed = true;

            MonoGlowClient.LOGGER.error(
                "Volumetric clouds disabled after error.",
                error
            );
        }
    }

    // =====================================
    // DRAW
    // =====================================

    private static void draw(
        Minecraft mc,
        MonoGlowConfig config,
        int colorTexture,
        int depthTexture,
        int width,
        int height
    ) throws Exception {

        int oldFramebuffer =
            glGetInteger(GL_DRAW_FRAMEBUFFER_BINDING);

        int oldProgram =
            glGetInteger(GL_CURRENT_PROGRAM);

        int oldVao =
            glGetInteger(GL_VERTEX_ARRAY_BINDING);

        int oldActive =
            glGetInteger(GL_ACTIVE_TEXTURE);

        glGetIntegerv(
            GL_VIEWPORT,
            VIEWPORT
        );

        boolean oldDepth =
            glIsEnabled(GL_DEPTH_TEST);

        boolean oldBlend =
            glIsEnabled(GL_BLEND);

        boolean oldCull =
            glIsEnabled(GL_CULL_FACE);

        boolean oldScissor =
            glIsEnabled(GL_SCISSOR_TEST);

        int oldSrcRgb =
            glGetInteger(GL_BLEND_SRC_RGB);

        int oldDstRgb =
            glGetInteger(GL_BLEND_DST_RGB);

        int oldSrcAlpha =
            glGetInteger(GL_BLEND_SRC_ALPHA);

        int oldDstAlpha =
            glGetInteger(GL_BLEND_DST_ALPHA);

        int oldEquationRgb =
            glGetInteger(GL_BLEND_EQUATION_RGB);

        int oldEquationAlpha =
            glGetInteger(GL_BLEND_EQUATION_ALPHA);

        glActiveTexture(GL_TEXTURE0);

        int oldTexture0 =
            glGetInteger(GL_TEXTURE_BINDING_2D);

        int oldNoise =
            glGetInteger(GL_TEXTURE_BINDING_3D);

        int oldSampler0 =
            glGetInteger(GL_SAMPLER_BINDING);

        glActiveTexture(GL_TEXTURE1);

        int oldTexture1 =
            glGetInteger(GL_TEXTURE_BINDING_2D);

        int oldSampler1 =
            glGetInteger(GL_SAMPLER_BINDING);

        glActiveTexture(GL_TEXTURE0);

        try {

            if (!initialized) {
                initialize();
            }

            int divisor = switch (
                config.cloudQuality
            ) {

                case 0 -> 4;

                case 1 -> 3;

                default -> 2;
            };

            int lowWidth =
                Math.max(1, width / divisor);

            int lowHeight =
                Math.max(1, height / divisor);

            resizeBuffer(
                lowWidth,
                lowHeight
            );

            glDisable(GL_DEPTH_TEST);

            glDisable(GL_CULL_FACE);

            glDisable(GL_SCISSOR_TEST);

            glDisable(GL_BLEND);

            glBindVertexArray(vertexArray);

            // =============================
            // PASS 1: VOLUMETRIC CLOUDS
            // =============================

            glBindFramebuffer(
                GL_DRAW_FRAMEBUFFER,
                volumeFramebuffer
            );

            glViewport(
                0,
                0,
                lowWidth,
                lowHeight
            );

            glActiveTexture(GL_TEXTURE0);

            glBindTexture(
                GL_TEXTURE_3D,
                noiseTexture
            );

            glBindSampler(
                0,
                noiseSampler
            );

            volumeShader.bind();

            float time =
                (System.nanoTime() - START_TIME)
                / 1_000_000_000.0f;

            volumeShader.setInt(
                "NoiseVolume",
                0
            );

            volumeShader.setVec2(
                "Resolution",
                width,
                height
            );

            volumeShader.setFloat(
                "Time",
                time
            );

            volumeShader.setFloat(
                "CameraYaw",
                mc.player.getYRot()
            );

            volumeShader.setFloat(
                "CameraPitch",
                mc.player.getXRot()
            );

            volumeShader.setFloat(
                "CameraFov",
                mc.options.fov().get()
            );

            int cameraPosition =
                glGetUniformLocation(
                    glGetInteger(GL_CURRENT_PROGRAM),
                    "CameraPosition"
                );

            glUniform3f(
                cameraPosition,
                (float) mc.player.getX(),
                (float) mc.player.getEyeY(),
                (float) mc.player.getZ()
            );

            volumeShader.setFloat(
                "CloudSpeed",
                config.cloudSpeed / 35.0f
            );

            volumeShader.setFloat(
                "CloudDensity",
                config.cloudDensity / 100.0f
            );

            volumeShader.setInt(
                "CloudQuality",
                config.cloudQuality
            );

            volumeShader.setInt(
                "Lightning",
                config.cloudLightning ? 1 : 0
            );

            glDrawArrays(
                GL_TRIANGLES,
                0,
                3
            );

            // =============================
            // PASS 2: UPSCALE AND COMPOSITE
            // =============================

            glBindFramebuffer(
                GL_DRAW_FRAMEBUFFER,
                outputFramebuffer
            );

            glFramebufferTexture2D(
                GL_DRAW_FRAMEBUFFER,
                GL_COLOR_ATTACHMENT0,
                GL_TEXTURE_2D,
                colorTexture,
                0
            );

            glDrawBuffer(
                GL_COLOR_ATTACHMENT0
            );

            if (glCheckFramebufferStatus(
                GL_DRAW_FRAMEBUFFER
            ) != GL_FRAMEBUFFER_COMPLETE) {

                throw new IllegalStateException(
                    "Cloud output framebuffer incomplete."
                );
            }

            glViewport(
                0,
                0,
                width,
                height
            );

            glEnable(GL_BLEND);

            glBlendEquation(GL_FUNC_ADD);

            glBlendFuncSeparate(
                GL_ONE,
                GL_ONE_MINUS_SRC_ALPHA,
                GL_ZERO,
                GL_ONE
            );

            glActiveTexture(GL_TEXTURE0);

            glBindTexture(
                GL_TEXTURE_2D,
                cloudTexture
            );

            glBindSampler(
                0,
                linearSampler
            );

            glActiveTexture(GL_TEXTURE1);

            glBindTexture(
                GL_TEXTURE_2D,
                depthTexture
            );

            glBindSampler(
                1,
                depthSampler
            );

            compositeShader.bind();

            compositeShader.setInt(
                "CloudTexture",
                0
            );

            compositeShader.setInt(
                "DepthTexture",
                1
            );

            glDrawArrays(
                GL_TRIANGLES,
                0,
                3
            );

        } finally {

            // =============================
            // RESTORE MINECRAFT GL STATE
            // =============================

            glBindVertexArray(oldVao);

            glUseProgram(oldProgram);

            glActiveTexture(GL_TEXTURE0);

            glBindSampler(
                0,
                oldSampler0
            );

            glBindTexture(
                GL_TEXTURE_2D,
                oldTexture0
            );

            glBindTexture(
                GL_TEXTURE_3D,
                oldNoise
            );

            glActiveTexture(GL_TEXTURE1);

            glBindSampler(
                1,
                oldSampler1
            );

            glBindTexture(
                GL_TEXTURE_2D,
                oldTexture1
            );

            glActiveTexture(oldActive);

            glBindFramebuffer(
                GL_DRAW_FRAMEBUFFER,
                oldFramebuffer
            );

            glViewport(
                VIEWPORT[0],
                VIEWPORT[1],
                VIEWPORT[2],
                VIEWPORT[3]
            );

            glBlendFuncSeparate(
                oldSrcRgb,
                oldDstRgb,
                oldSrcAlpha,
                oldDstAlpha
            );

            glBlendEquationSeparate(
                oldEquationRgb,
                oldEquationAlpha
            );

            restore(
                GL_DEPTH_TEST,
                oldDepth
            );

            restore(
                GL_BLEND,
                oldBlend
            );

            restore(
                GL_CULL_FACE,
                oldCull
            );

            restore(
                GL_SCISSOR_TEST,
                oldScissor
            );
        }
    }

    private static void restore(
        int capability,
        boolean enabled
    ) {

        if (enabled) {

            glEnable(capability);

        } else {

            glDisable(capability);
        }
    }
}
