import { useMemo, useState, useEffect } from 'react';
import { collection, query, orderBy, limit, onSnapshot, where, Timestamp } from 'firebase/firestore';
import { format, subDays, startOfDay } from 'date-fns';
import { Activity as ActivityIcon, TrendingDown, Search, BarChart3, Zap, ArrowRight, Clock, Users } from 'lucide-react';
import Layout from '../components/Layout';
import { db } from '../firebase';

/* ────────────────────────────────────────────────────────────────
   Helper: live Firestore listener for app_events
   ──────────────────────────────────────────────────────────────── */
const useEvents = (dayRange = 7) => {
  const [events, setEvents] = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const since = Timestamp.fromDate(startOfDay(subDays(new Date(), dayRange)));
    const q = query(
      collection(db, 'app_events'),
      where('timestamp', '>=', since),
      orderBy('timestamp', 'desc'),
      limit(5000),
    );
    const unsub = onSnapshot(q, (snap) => {
      const docs = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
      setEvents(docs);
      setLoading(false);
    }, () => setLoading(false));
    return () => unsub();
  }, [dayRange]);

  return { events, loading };
};

/* ────────────────────────────────────────────────────────────────
   Page Component
   ──────────────────────────────────────────────────────────────── */
const Activity = () => {
  const [range, setRange] = useState(7);
  const { events, loading } = useEvents(range);

  /* ── Derived analytics ─────────────────────────────────────── */

  const analytics = useMemo(() => {
    if (!events.length) return null;

    // Group by event type
    const byCat = {};
    const screenCounts = {};
    const searchQueries = {};
    const uniqueUsers = new Set();
    let todayCount = 0;
    const todayStart = startOfDay(new Date()).getTime();

    events.forEach((e) => {
      byCat[e.event] = (byCat[e.event] || 0) + 1;
      if (e.screen) screenCounts[e.screen] = (screenCounts[e.screen] || 0) + 1;
      if (e.userId) uniqueUsers.add(e.userId);

      const ts = e.timestamp?.toDate?.() ?? (e.timestamp?.seconds ? new Date(e.timestamp.seconds * 1000) : null);
      if (ts && ts.getTime() >= todayStart) todayCount++;

      if ((e.event === 'search' || e.event === 'smart_search_start') && e.metadata?.query) {
        const q = e.metadata.query.toLowerCase().trim();
        if (q) searchQueries[q] = (searchQueries[q] || 0) + 1;
      }
    });

    // Smart search funnel
    const funnelStarts = byCat['smart_search_start'] || 0;
    const funnelSteps = events.filter((e) => e.event === 'smart_search_step');
    const funnelCompleted = byCat['smart_search_complete'] || 0;
    const funnelAbandoned = byCat['smart_search_abandon'] || 0;
    const funnelUsed = byCat['use_selection'] || 0;

    // Step breakdown
    const stepBreakdown = {};
    funnelSteps.forEach((e) => {
      const key = `Step ${e.metadata?.stepNumber ?? '?'}: ${e.metadata?.stepName ?? 'Unknown'}`;
      if (!stepBreakdown[key]) stepBreakdown[key] = { total: 0, skip: 0, select: 0, manual: 0 };
      stepBreakdown[key].total++;
      const action = e.metadata?.action || 'select';
      if (stepBreakdown[key][action] !== undefined) stepBreakdown[key][action]++;
    });

    // Top searches
    const topSearches = Object.entries(searchQueries)
      .sort((a, b) => b[1] - a[1])
      .slice(0, 10);

    // Feature usage
    const featureLabels = {
      search: 'Normal Search',
      smart_search_start: 'Smart Search',
      package_view: 'Package Views',
      cart_add: 'Cart Add',
      ocr_scan: 'OCR Scan',
      feedback_submit: 'Feedback',
    };
    const featureUsage = Object.entries(featureLabels).map(([key, label]) => ({
      label,
      count: byCat[key] || 0,
    })).sort((a, b) => b.count - a.count);

    // Screen traffic
    const screenTraffic = Object.entries(screenCounts)
      .map(([screen, count]) => ({ screen, count }))
      .sort((a, b) => b.count - a.count);

    return {
      totalEvents: events.length,
      todayCount,
      uniqueUsers: uniqueUsers.size,
      byCat,
      featureUsage,
      screenTraffic,
      topSearches,
      funnel: { starts: funnelStarts, completed: funnelCompleted, abandoned: funnelAbandoned, used: funnelUsed },
      stepBreakdown,
    };
  }, [events]);

  // Recent events (last 50)
  const recentEvents = useMemo(() => events.slice(0, 50), [events]);

  const fmtTs = (ts) => {
    if (!ts) return '-';
    const d = ts.toDate?.() ?? (ts.seconds ? new Date(ts.seconds * 1000) : null);
    if (!d) return '-';
    try { return format(d, 'dd MMM, hh:mm a'); } catch { return '-'; }
  };

  /* ── Render ─────────────────────────────────────────────────── */
  return (
    <Layout>
      {/* Header */}
      <div className="act-header">
        <div>
          <h1>Activity</h1>
          <p style={{ color: 'var(--text-secondary)', marginTop: 4 }}>App-wide user behavior & funnel analytics</p>
        </div>
        <div className="act-range-pills">
          {[1, 7, 14, 30].map((d) => (
            <button key={d} className={`act-pill ${range === d ? 'active' : ''}`} onClick={() => setRange(d)}>
              {d === 1 ? 'Today' : `${d}D`}
            </button>
          ))}
        </div>
      </div>

      {loading && <div style={{ padding: '2rem', textAlign: 'center', color: 'var(--text-secondary)' }}>Loading events...</div>}

      {!loading && analytics && (
        <>
          {/* Summary Cards */}
          <div className="act-cards">
            <div className="act-stat-card">
              <Zap size={20} color="var(--primary-blue)" />
              <div><p>Total Events</p><h3>{analytics.totalEvents.toLocaleString()}</h3></div>
            </div>
            <div className="act-stat-card">
              <Clock size={20} color="#10b981" />
              <div><p>Events Today</p><h3>{analytics.todayCount.toLocaleString()}</h3></div>
            </div>
            <div className="act-stat-card">
              <Users size={20} color="#8b5cf6" />
              <div><p>Active Users</p><h3>{analytics.uniqueUsers}</h3></div>
            </div>
            <div className="act-stat-card">
              <Search size={20} color="#f59e0b" />
              <div><p>Searches</p><h3>{(analytics.byCat['search'] || 0) + (analytics.byCat['smart_search_start'] || 0)}</h3></div>
            </div>
          </div>

          {/* Feature Usage + Screen Traffic */}
          <div className="act-row">
            {/* Feature Usage */}
            <div className="card act-section">
              <h2><BarChart3 size={18} /> Feature Usage</h2>
              <div className="act-bar-chart">
                {analytics.featureUsage.map((f) => {
                  const max = analytics.featureUsage[0]?.count || 1;
                  const pct = Math.round((f.count / max) * 100);
                  return (
                    <div key={f.label} className="act-bar-row">
                      <span className="act-bar-label">{f.label}</span>
                      <div className="act-bar-track">
                        <div className="act-bar-fill" style={{ width: `${pct}%` }} />
                      </div>
                      <span className="act-bar-count">{f.count}</span>
                    </div>
                  );
                })}
              </div>
            </div>

            {/* Screen Traffic */}
            <div className="card act-section">
              <h2><ActivityIcon size={18} /> Screen Traffic</h2>
              <table className="act-table">
                <thead><tr><th>Screen</th><th>Visits</th><th>%</th></tr></thead>
                <tbody>
                  {analytics.screenTraffic.map((s) => {
                    const total = analytics.screenTraffic.reduce((a, b) => a + b.count, 0);
                    return (
                      <tr key={s.screen}>
                        <td style={{ fontWeight: 600, textTransform: 'capitalize' }}>{s.screen.replace('_', ' ')}</td>
                        <td>{s.count}</td>
                        <td>{total > 0 ? Math.round((s.count / total) * 100) : 0}%</td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          </div>

          {/* Smart Search Funnel */}
          <div className="card act-section">
            <h2><TrendingDown size={18} /> Smart Search Funnel</h2>
            {analytics.funnel.starts === 0 ? (
              <p style={{ color: 'var(--text-secondary)', padding: '1rem 0' }}>No smart search data for this period.</p>
            ) : (
              <>
                <div className="act-funnel">
                  {[
                    { label: 'Started', value: analytics.funnel.starts, color: '#3b82f6' },
                    { label: 'Completed', value: analytics.funnel.completed, color: '#10b981' },
                    { label: 'Used Selection', value: analytics.funnel.used, color: '#8b5cf6' },
                    { label: 'Abandoned', value: analytics.funnel.abandoned, color: '#ef4444' },
                  ].map((stage, i, arr) => (
                    <div key={stage.label} className="act-funnel-stage">
                      <div className="act-funnel-bar" style={{
                        width: `${Math.max(8, (stage.value / analytics.funnel.starts) * 100)}%`,
                        backgroundColor: stage.color,
                      }}>
                        <span>{stage.value}</span>
                      </div>
                      <div className="act-funnel-label">
                        {stage.label}
                        <span className="act-funnel-pct">
                          {analytics.funnel.starts > 0 ? Math.round((stage.value / analytics.funnel.starts) * 100) : 0}%
                        </span>
                      </div>
                      {i < arr.length - 1 && i < 2 && (
                        <div className="act-funnel-arrow"><ArrowRight size={14} /></div>
                      )}
                    </div>
                  ))}
                </div>

                {/* Step Breakdown */}
                {Object.keys(analytics.stepBreakdown).length > 0 && (
                  <>
                    <h3 style={{ margin: '1.2rem 0 0.5rem', fontSize: '0.95rem', fontWeight: 700 }}>Step Breakdown</h3>
                    <table className="act-table">
                      <thead><tr><th>Step</th><th>Interactions</th><th>Selected</th><th>Skipped</th><th>Manual</th></tr></thead>
                      <tbody>
                        {Object.entries(analytics.stepBreakdown).map(([step, data]) => (
                          <tr key={step}>
                            <td style={{ fontWeight: 600 }}>{step}</td>
                            <td>{data.total}</td>
                            <td style={{ color: '#10b981' }}>{data.select}</td>
                            <td style={{ color: '#f59e0b' }}>{data.skip}</td>
                            <td style={{ color: '#8b5cf6' }}>{data.manual}</td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </>
                )}
              </>
            )}
          </div>

          {/* Top Searches + Recent Activity */}
          <div className="act-row">
            {/* Top Searches */}
            <div className="card act-section">
              <h2><Search size={18} /> Top Searches</h2>
              {analytics.topSearches.length === 0 ? (
                <p style={{ color: 'var(--text-secondary)', padding: '1rem 0' }}>No search data.</p>
              ) : (
                <table className="act-table">
                  <thead><tr><th>#</th><th>Query</th><th>Count</th></tr></thead>
                  <tbody>
                    {analytics.topSearches.map(([q, count], i) => (
                      <tr key={q}>
                        <td style={{ color: 'var(--text-secondary)', fontWeight: 700 }}>{i + 1}</td>
                        <td style={{ fontWeight: 600 }}>{q}</td>
                        <td>{count}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              )}
            </div>

            {/* Recent Activity */}
            <div className="card act-section">
              <h2><Clock size={18} /> Recent Activity</h2>
              <div className="act-feed">
                {recentEvents.map((e) => (
                  <div key={e.id} className="act-feed-item">
                    <span className={`act-event-badge ${e.event?.includes('abandon') ? 'danger' : e.event?.includes('complete') || e.event?.includes('use_selection') ? 'success' : ''}`}>
                      {e.event}
                    </span>
                    <span className="act-feed-screen">{e.screen}</span>
                    {e.metadata?.query && <span className="act-feed-meta">"{e.metadata.query}"</span>}
                    {e.metadata?.packageCode && <span className="act-feed-meta">{e.metadata.packageCode}</span>}
                    <span className="act-feed-time">{fmtTs(e.timestamp)}</span>
                  </div>
                ))}
              </div>
            </div>
          </div>
        </>
      )}

      {!loading && !analytics && (
        <div style={{ padding: '3rem', textAlign: 'center', color: 'var(--text-secondary)' }}>
          <ActivityIcon size={48} style={{ marginBottom: 16, opacity: 0.3 }} />
          <p>No activity data yet. Events will appear here as users interact with the app.</p>
        </div>
      )}

      <style>{`
        .act-header {
          display: flex;
          justify-content: space-between;
          align-items: center;
          margin-bottom: 1.25rem;
          flex-wrap: wrap;
          gap: 0.75rem;
        }
        .act-range-pills {
          display: flex;
          gap: 0.35rem;
        }
        .act-pill {
          padding: 0.35rem 0.85rem;
          border-radius: 999px;
          border: 1px solid var(--border-color);
          background: var(--bg-secondary, #f8fafc);
          font-size: 0.82rem;
          font-weight: 600;
          cursor: pointer;
          transition: all 0.15s;
        }
        .act-pill:hover { border-color: var(--primary-blue); color: var(--primary-blue); }
        .act-pill.active {
          background: var(--primary-blue);
          color: white;
          border-color: var(--primary-blue);
        }

        .act-cards {
          display: grid;
          grid-template-columns: repeat(auto-fit, minmax(180px, 1fr));
          gap: 0.85rem;
          margin-bottom: 1.25rem;
        }
        .act-stat-card {
          display: flex;
          align-items: center;
          gap: 0.75rem;
          padding: 1rem 1.15rem;
          background: white;
          border: 1px solid var(--border-color);
          border-radius: var(--radius-lg, 12px);
          box-shadow: 0 1px 3px rgba(0,0,0,0.04);
        }
        .act-stat-card p {
          color: var(--text-secondary);
          font-size: 0.8rem;
          margin: 0;
        }
        .act-stat-card h3 {
          margin: 0.15rem 0 0;
          font-size: 1.4rem;
        }

        .act-row {
          display: grid;
          grid-template-columns: 1fr 1fr;
          gap: 1rem;
          margin-bottom: 1rem;
        }
        @media (max-width: 900px) {
          .act-row { grid-template-columns: 1fr; }
        }

        .act-section {
          padding: 1.15rem;
        }
        .act-section h2 {
          display: flex;
          align-items: center;
          gap: 0.5rem;
          font-size: 1rem;
          font-weight: 700;
          margin: 0 0 0.85rem;
        }

        /* Bar chart */
        .act-bar-chart { display: flex; flex-direction: column; gap: 0.55rem; }
        .act-bar-row { display: flex; align-items: center; gap: 0.5rem; }
        .act-bar-label { width: 120px; font-size: 0.82rem; font-weight: 600; flex-shrink: 0; }
        .act-bar-track { flex: 1; height: 20px; background: #f1f5f9; border-radius: 6px; overflow: hidden; }
        .act-bar-fill { height: 100%; background: var(--primary-blue); border-radius: 6px; transition: width 0.4s ease; min-width: 2px; }
        .act-bar-count { width: 40px; text-align: right; font-weight: 700; font-size: 0.85rem; color: var(--text-secondary); }

        /* Table */
        .act-table { width: 100%; border-collapse: collapse; font-size: 0.85rem; }
        .act-table th {
          text-align: left;
          padding: 0.5rem 0.6rem;
          border-bottom: 2px solid #e2e8f0;
          color: var(--text-secondary);
          font-size: 0.75rem;
          font-weight: 700;
          text-transform: uppercase;
          letter-spacing: 0.04em;
        }
        .act-table td {
          padding: 0.5rem 0.6rem;
          border-bottom: 1px solid #f1f5f9;
        }

        /* Funnel */
        .act-funnel {
          display: flex;
          flex-direction: column;
          gap: 0.65rem;
          margin-top: 0.5rem;
        }
        .act-funnel-stage { position: relative; }
        .act-funnel-bar {
          height: 32px;
          border-radius: 8px;
          display: flex;
          align-items: center;
          padding: 0 12px;
          color: white;
          font-weight: 700;
          font-size: 0.85rem;
          transition: width 0.5s ease;
        }
        .act-funnel-label {
          display: flex;
          align-items: center;
          gap: 0.4rem;
          margin-top: 2px;
          font-size: 0.8rem;
          font-weight: 600;
          color: #334155;
        }
        .act-funnel-pct {
          color: var(--text-secondary);
          font-weight: 500;
        }
        .act-funnel-arrow {
          display: none;
        }

        /* Activity feed */
        .act-feed {
          display: flex;
          flex-direction: column;
          gap: 0.35rem;
          max-height: 400px;
          overflow-y: auto;
        }
        .act-feed-item {
          display: flex;
          align-items: center;
          gap: 0.45rem;
          padding: 0.4rem 0;
          border-bottom: 1px solid #f8fafc;
          flex-wrap: wrap;
        }
        .act-event-badge {
          display: inline-block;
          padding: 0.15rem 0.55rem;
          border-radius: 999px;
          font-size: 0.72rem;
          font-weight: 700;
          background: #dbeafe;
          color: #1d4ed8;
          white-space: nowrap;
        }
        .act-event-badge.danger { background: #fee2e2; color: #b91c1c; }
        .act-event-badge.success { background: #d1fae5; color: #047857; }
        .act-feed-screen {
          font-size: 0.75rem;
          color: var(--text-secondary);
          font-weight: 600;
          text-transform: capitalize;
        }
        .act-feed-meta {
          font-size: 0.75rem;
          color: #64748b;
          font-style: italic;
          max-width: 130px;
          overflow: hidden;
          text-overflow: ellipsis;
          white-space: nowrap;
        }
        .act-feed-time {
          margin-left: auto;
          font-size: 0.7rem;
          color: var(--text-secondary);
          white-space: nowrap;
        }
      `}</style>
    </Layout>
  );
};

export default Activity;
