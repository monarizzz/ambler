import type { NextConfig } from "next";

/** ブランチごとのプレビューのホスト名に当てはまる条件。destination では、ブランチの部分を :branch で使える */
const previewHost = {
  type: "host" as const,
  value: "(?<branch>[a-z0-9-]+)\\.web-preview\\.monelog\\.me",
};

const nextConfig: NextConfig = {
  /** 本番と stg は Cloudflare が /api/* を API の Worker へ振り分ける。振り分けのルートが使えないプレビューと next dev のときだけ、Web から中継する */
  async rewrites() {
    if (process.env.NODE_ENV !== "development") {
      return [
        {
          // 自分のドメインのプレビューは Worker から呼べない（エラー 1053）ため、workers.dev の URL へ流す
          source: "/api/:path*",
          has: [previewHost],
          destination:
            "https://:branch-server.monariza915.workers.dev/api/:path*",
        },
      ];
    }

    const baseUrl = process.env.NEXT_PUBLIC_API_BASE_URL;

    if (!baseUrl) {
      throw new Error("NEXT_PUBLIC_API_BASE_URL が設定されていません");
    }

    return [{ source: "/api/:path*", destination: `${baseUrl}/api/:path*` }];
  },
  /** API の /api/login は / へリダイレクトするが、中継すると API 側の / を読みに行ってしまうため、プレビューでは Web が返す */
  async redirects() {
    return [
      {
        source: "/api/login",
        has: [previewHost],
        destination: "/",
        permanent: false,
      },
    ];
  },
  /** 自分のドメインのプレビューには、workers.dev と違い noindex が付かない */
  async headers() {
    return [
      {
        source: "/:path*",
        has: [previewHost],
        headers: [{ key: "X-Robots-Tag", value: "noindex" }],
      },
    ];
  },
  turbopack: {
    rules: {
      "*.svg": {
        loaders: ["@svgr/webpack"],
        as: "*.js",
      },
    },
  },
};

export default nextConfig;
