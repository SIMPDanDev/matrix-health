import type { NextConfig } from "next";

// Фото товаров и PDF лежат в Supabase Storage — разрешаем next/image грузить их оттуда.
function supabaseImages() {
  try {
    const url = new URL(process.env.NEXT_PUBLIC_SUPABASE_URL ?? "");
    return [new URL(`${url.origin}/storage/v1/object/public/**`)];
  } catch {
    return [];
  }
}

// Заголовки безопасности — общий список с src/proxy.ts
import { SECURITY_HEADERS } from './src/lib/security-headers'

const nextConfig: NextConfig = {
  // Не сообщаем, на чём сделан сайт
  poweredByHeader: false,
  // Заголовок, описание, canonical и hreflang — всегда в <head>, а не потоком в <body>:
  // Google не учитывает canonical вне <head> («Канонический вариант не выбран пользователем» в Search Console).
  // Метаданные берутся из кеша, так что первая отрисовка почти не замедляется.
  htmlLimitedBots: /.*/,
  async headers() {
    return [{ source: '/:path*', headers: SECURITY_HEADERS }]
  },
  cacheComponents: true,
  partialPrefetching: true,
  images: {
    remotePatterns: supabaseImages(),
  },
  experimental: {
    // Своя 404 для адресов вне /en, /ro, /ru и /admin (у сайта и админки разные корневые layout'ы)
    globalNotFound: true,
    // Загрузка фото и PDF из админки идёт через Server Actions
    serverActions: {
      bodySizeLimit: "30mb",
    },
    proxyClientMaxBodySize: "30mb",
  },
  turbopack: {
    rules: {
      "*.css": {
        loaders: ["@tailwindcss/turbopack"],
        as: "*.css",
      },
    },
  },
};

export default nextConfig;
