package com.identixia.facesdk;

import androidx.annotation.NonNull;
import com.identixia.FaceSdk;
import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import java.util.Map;
import java.util.ArrayList;
import java.util.HashMap;
import org.json.JSONObject;

public final class IdentixiaFacesdkPlugin implements FlutterPlugin, MethodChannel.MethodCallHandler {
    private MethodChannel channel;
    private long ctx;
    private final HashMap<String, Long> contexts = new HashMap<>();

    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        channel = new MethodChannel(binding.getBinaryMessenger(), "identixia_facesdk");
        channel.setMethodCallHandler(this);
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        try {
        if ("activate".equals(call.method)) {
            FaceSdk.activate((String) call.arguments);
            result.success(null);
        } else if ("open".equals(call.method)) {
            String config = (String) call.arguments;
            String pipeline = "default";
            try { pipeline = new JSONObject(config).optString("pipeline", "default"); } catch (Exception ignored) {}
            Long existing = contexts.get(pipeline);
            if (existing != null) ctx = existing;
            else {
                ctx = FaceSdk.open(config);
                contexts.put(pipeline, ctx);
            }
            result.success(null);
        } else if ("execute".equals(call.method)) {
            Map<?, ?> args = (Map<?, ?>) call.arguments;
            Map<?, ?> parts = (Map<?, ?>) args.get("parts");
            ArrayList<String> names = new ArrayList<>();
            ArrayList<byte[]> bytes = new ArrayList<>();
            if (parts != null) {
                for (Map.Entry<?, ?> part : parts.entrySet()) {
                    names.add((String) part.getKey());
                    bytes.add((byte[]) part.getValue());
                }
            }
            result.success(FaceSdk.execute(ctx, (String) args.get("request"),
                names.toArray(new String[0]), bytes.toArray(new byte[0][])));
        } else if ("close".equals(call.method)) {
            for (long handle : contexts.values()) FaceSdk.close(handle);
            contexts.clear();
            ctx = 0;
            result.success(null);
        } else {
            result.notImplemented();
        }
        } catch (Exception error) {
            result.error("identixia", error.toString(), null);
        }
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        channel.setMethodCallHandler(null);
        for (long handle : contexts.values()) FaceSdk.close(handle);
        contexts.clear();
        ctx = 0;
    }
}
