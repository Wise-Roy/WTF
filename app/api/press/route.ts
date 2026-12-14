import { NextResponse } from "next/server";
import { supabaseAdmin } from "@/lib/supabase-admin";
import { PUBLIC_CACHE_HEADERS } from "@/lib/constants";

export const dynamic = "force-dynamic";

export async function GET() {
  const { data, error } = await supabaseAdmin
    .from("hero_settings")
    .select("press_images, press_description")
    .limit(1)
    .single();

  if (error) {
    return NextResponse.json({ success: false, message: error.message }, { status: 500 });
  }

  const images: string[] = Array.isArray(data.press_images)
    ? data.press_images.filter(Boolean)
    : [];

  return NextResponse.json({ success: true, data: { images, description: data.press_description || "" } }, { headers: PUBLIC_CACHE_HEADERS });
}
