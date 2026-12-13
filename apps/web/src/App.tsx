import { useEffect, useState } from "react";

type Gateway = {
  id: string;
  name: string;
  region: string;
  endpoint: string;
  status: string;
};

const API = import.meta.env.VITE_API_BASE_URL ?? "http://localhost:8080";

export default function App() {
  const [gateways, setGateways] = useState<Gateway[]>([]);
  const [apiState, setApiState] = useState<"loading" | "online" | "offline">("loading");

  useEffect(() => {
    Promise.all([
      fetch(`${API}/health`).then((r) => {
        if (!r.ok) throw new Error("API unavailable");
        return r.json();
      }),
      fetch(`${API}/api/v1/gateways`).then((r) => {
        if (!r.ok) throw new Error("Gateway list unavailable");
        return r.json();
      }),
    ])
      .then(([, result]) => {
        setGateways(result.data ?? []);
        setApiState("online");
      })
      .catch(() => setApiState("offline"));
  }, []);

  return (
    <main className="shell">
      <nav className="nav">
        <div className="brand"><span className="brand-mark">↗</span> OpenVPN Community</div>
        <span className={`status ${apiState}`}>API {apiState}</span>
      </nav>

      <section className="hero">
        <p className="eyebrow">COMMUNITY-POWERED · OPEN SOURCE</p>
        <h1>A more open internet<br /><span>starts with privacy.</span></h1>
        <p className="intro">
          An open-source VPN project built around WireGuard, transparent infrastructure
          and privacy-respecting defaults.
        </p>
        <div className="notice">
          <strong>Developer preview</strong>
          <span>This local dashboard is a scaffold. No VPN tunnel is configured yet.</span>
        </div>
      </section>

      <section className="panel">
        <div className="section-heading">
          <div>
            <p className="eyebrow">NETWORK</p>
            <h2>Gateway availability</h2>
          </div>
          <span className="count">{gateways.length} listed</span>
        </div>

        {apiState === "loading" && <p className="muted">Loading gateway information…</p>}
        {apiState === "offline" && (
          <p className="error">Cannot reach the API. Check that Docker Compose is running.</p>
        )}
        {gateways.map((gateway) => (
          <article className="gateway" key={gateway.id}>
            <div className="location-icon">◎</div>
            <div className="gateway-info">
              <strong>{gateway.name}</strong>
              <span>{gateway.region} · {gateway.endpoint}</span>
            </div>
            <span className="demo-pill">{gateway.status}</span>
          </article>
        ))}
      </section>

      <footer>
        <span>Built in the open.</span>
        <span>WireGuard-based · Not a production VPN</span>
      </footer>
    </main>
  );
}
