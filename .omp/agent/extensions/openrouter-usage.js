export default function (pi) {
	pi.registerProvider("openrouter", {
		usage: {
			id: "openrouter",
			cacheVersion: "openrouter-key-v2",
			async fetchUsage(params, { fetch }) {
				const cred = params?.credential ?? params;
				const key = cred?.apiKey ?? cred?.key;
				if (typeof key !== "string") return null;

				const res = await fetch("https://openrouter.ai/api/v1/key", {
					headers: { Authorization: `Bearer ${key}` },
				});
				if (!res.ok) return null;
				const payload = await res.json();
				const data = payload?.data;
				if (!data || typeof data !== "object") return null;

				const limits = [];
				if (typeof data.limit === "number") {
					limits.push({
						id: "credits",
						label: "OpenRouter credits",
						scope: { provider: "openrouter" },
						amount: {
							used: typeof data.usage === "number" ? data.usage : 0,
							limit: data.limit,
							unit: "usd",
						},
					});
				} else {
					limits.push({
						id: "spend",
						label: "OpenRouter spend",
						scope: { provider: "openrouter" },
						amount: {
							used: typeof data.usage === "number" ? data.usage : 0,
							unit: "usd",
						},
					});
				}
				const free = data.free_model_daily_requests;
				if (free && typeof free.limit === "number") {
					limits.push({
						id: "free-model-requests",
						label: "Free model requests (daily)",
						scope: { provider: "openrouter" },
						amount: {
							used: typeof free.used === "number" ? free.used : 0,
							limit: free.limit,
							unit: "requests",
						},
					});
				}
				return {
					provider: "openrouter",
					fetchedAt: Date.now(),
					limits,
				};
			},
		},
	});
}
