package com.gamestudio100.kisisel.bridge;

import android.content.ContentProvider;
import android.content.ContentValues;
import android.content.Context;
import android.content.SharedPreferences;
import android.database.Cursor;
import android.net.Uri;

import com.google.android.gms.wearable.PutDataMapRequest;
import com.google.android.gms.wearable.Wearable;

/**
 * Telefondan saate köprü (yalnız saat pilotu açık derlemelerde eklenir; bkz.
 * tool/add_wear.py). Uygulama açılırken başlar, ana ekran widget verisi
 * ("w_prayer", "w_puzzle"; kisisel-motoru home_widget) değişince saate
 * Data Layer ile gönderir. Aynı veri yeniden gönderilmez (Data Layer
 * değişmeyen öğeyi iletmez). Google Play hizmetleri yoksa sessizce durur.
 */
public class WearBridge extends ContentProvider implements SharedPreferences.OnSharedPreferenceChangeListener {
    static final String PREFS = "HomeWidgetPreferences";
    static final String PATH = "/kisisel/watch";

    private SharedPreferences prefs;

    @Override
    public boolean onCreate() {
        Context c = getContext();
        if (c == null) return false;
        prefs = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
        prefs.registerOnSharedPreferenceChangeListener(this);
        push(c);
        return true;
    }

    @Override
    public void onSharedPreferenceChanged(SharedPreferences p, String key) {
        if ("w_prayer".equals(key) || "w_puzzle".equals(key)) push(getContext());
    }

    private static String str(SharedPreferences p, String key) {
        Object v = p.getAll().get(key);
        return v instanceof String ? (String) v : "";
    }

    private void push(Context c) {
        if (c == null || prefs == null) return;
        String prayer = str(prefs, "w_prayer");
        String puzzle = str(prefs, "w_puzzle");
        if (prayer.isEmpty() && puzzle.isEmpty()) return;
        try {
            PutDataMapRequest r = PutDataMapRequest.create(PATH);
            r.getDataMap().putString("prayer", prayer);
            r.getDataMap().putString("puzzle", puzzle);
            Wearable.getDataClient(c).putDataItem(r.asPutDataRequest().setUrgent())
                .addOnFailureListener(e -> { /* saat ya da Play hizmetleri yok */ });
        } catch (Exception ignored) {
        }
    }

    @Override
    public Cursor query(Uri uri, String[] projection, String selection, String[] selectionArgs, String sortOrder) {
        return null;
    }

    @Override
    public String getType(Uri uri) {
        return null;
    }

    @Override
    public Uri insert(Uri uri, ContentValues values) {
        return null;
    }

    @Override
    public int delete(Uri uri, String selection, String[] selectionArgs) {
        return 0;
    }

    @Override
    public int update(Uri uri, ContentValues values, String selection, String[] selectionArgs) {
        return 0;
    }
}
