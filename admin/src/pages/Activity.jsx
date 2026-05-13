import { useMemo, useState, useEffect, useRef, useCallback } from 'react';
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
  const [fading, setFading] = useState(false);
  const { events, loading } = useEvents(range);

  const handleRangeChange = useCallback((d) => {
    if (d === range) return;
    setFading(true);
    setTimeout(() => {
      setRange(d);
      setTimeout(() => setFading(false), 50);
    }, 180);
  }, [range]);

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

    // Session Tracking
    let totalSessionDuration = 0;
    let sessionCount = 0;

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

      if (e.event === 'session_end' && e.metadata?.duration_seconds) {
        totalSessionDuration += e.metadata.duration_seconds;
        sessionCount++;
      }
    });

    const avgSessionSeconds = sessionCount > 0 ? Math.round(totalSessionDuration / sessionCount) : 0;
    const avgSessionMins = Math.floor(avgSessionSeconds / 60);
    const avgSessionSecs = avgSessionSeconds % 60;
    const avgSessionDurationStr = avgSessionMins > 0 ? `${avgSessionMins}m ${avgSessionSecs}s` : `${avgSessionSecs}s`;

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
      sessionCount,
      avgSessionDurationStr,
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
          <p style={{ color: 'var(--text-secondary)', marginTop: 4 }}>App-wide user behavior &amp; funnel analytics</p>
        </div>
        <div className="act-range-pills">
          {[1, 7, 14, 30].map((d) => (
            <button
              key={d}
              className={`act-pill ${range === d ? 'active' : ''}`}
              onClick={() => handleRangeChange(d)}
            >
              {d === 1 ? 'Today' : `${d}D`}
            </button>
          ))}
        </div>
      </div>

      {loading && (
        <div style={{ padding: '2rem', textAlign: 'center', color: 'var(--text-secondary)' }}>
          <div className="act-loading-dots"><span /><span /><span /></div>
          <p style={{ marginTop: '0.75rem', fontSize: '0.9rem' }}>Loading events…</p>
        </div>
      )}

      <div className={`act-content ${fading ? 'act-fade-out' : 'act-fade-in'}`}>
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
                <ActivityIcon size={20} color="#ec4899" />
                <div><p>Total Sessions</p><h3>{analytics.sessionCount.toLocaleString()}</h3></div>
              </div>
              <div className="act-stat-card">
                <Clock size={20} color="#f43f5e" />
                <div><p>Avg Duration</p><h3>{analytics.avgSessionDurationStr}</h3></div>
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
                      <div style={{ maxHeight: '230px', overflowY: 'auto', borderRadius: '8px', border: '1px solid #e2e8f0' }}>
                        <table className="act-table" style={{ marginBottom: 0 }}>
                          <thead style={{ position: 'sticky', top: 0, background: 'var(--bg-surface)', zIndex: 1 }}>
                            <tr><th>Step</th><th>Interactions</th><th>Selected</th><th>Skipped</th><th>Manual</th></tr>
                          </thead>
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
                      </div>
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
      </div>

      <style>{`
        /* ── Fade transition ─────────────────────────────────── */
        .act-content {
          will-change: opacity, transform;
        }
        @keyframes actFadeIn {
          from { opacity: 0; transform: translateY(6px); }
          to   { opacity: 1; transform: translateY(0); }
        }
        @keyframes actFadeOut {
          from { opacity: 1; transform: translateY(0); }
          to   { opacity: 0; transform: translateY(-4px); }
        }
        .act-fade-in  { animation: actFadeIn  0.22s cubic-bezier(0.4,0,0.2,1) both; }
        .act-fade-out { animation: actFadeOut 0.18s cubic-bezier(0.4,0,0.2,1) both; }

        /* ── Loading dots ────────────────────────────────────── */
        .act-loading-dots { display: flex; justify-content: center; gap: 6px; }
        .act-loading-dots span {
          width: 8px; height: 8px; border-radius: 50%;
          background: var(--primary-blue); opacity: 0.3;
          animation: dotPulse 1.2s ease-in-out infinite;
        }
        .act-loading-dots span:nth-child(2) { animation-delay: 0.2s; }
        .act-loading-dots span:nth-child(3) { animation-delay: 0.4s; }
        @keyframes dotPulse {
          0%, 80%, 100% { opacity: 0.3; transform: scale(0.8); }
          40%            { opacity: 1;   transform: scale(1);   }
        }

        /* ── Header ──────────────────────────────────────────── */
        .act-header {
          display: flex;
          justify-content: space-between;
          align-items: center;
          margin-bottom: 1.25rem;
          flex-wrap: wrap;
          gap: 0.75rem;
        }
        .act-header h1 { font-size: 1.5rem; }

        /* ── Range pills ─────────────────────────────────────── */
        .act-range-pills {
          display: flex;
          gap: 0.35rem;
          flex-wrap: wrap;
        }
        .act-pill {
          padding: 0.45rem 1rem;
          border-radius: 999px;
          border: 1.5px solid var(--border-color);
          background: var(--bg-surface-hover);
          color: var(--text-main);
          font-size: 0.85rem;
          font-weight: 600;
          cursor: pointer;
          min-width: 52px;
          text-align: center;
          transition:
            background 0.25s cubic-bezier(0.4,0,0.2,1),
            border-color 0.25s cubic-bezier(0.4,0,0.2,1),
            color 0.25s cubic-bezier(0.4,0,0.2,1),
            box-shadow 0.25s cubic-bezier(0.4,0,0.2,1),
            transform 0.15s cubic-bezier(0.4,0,0.2,1);
        }
        .act-pill:hover:not(.active) {
          border-color: var(--primary-blue);
          color: var(--primary-blue);
          background: var(--sidebar-hover);
        }
        .act-pill:active { transform: scale(0.94); }
        .act-pill.active {
          background: var(--primary-blue);
          color: white;
          border-color: var(--primary-blue);
          box-shadow: 0 2px 8px rgba(37,99,235,0.25);
        }

        /* ── Summary cards ───────────────────────────────────── */
        .act-cards {
          display: grid;
          grid-template-columns: repeat(auto-fit, minmax(160px, 1fr));
          gap: 0.85rem;
          margin-bottom: 1.25rem;
        }
        .act-stat-card {
          display: flex;
          align-items: center;
          gap: 0.75rem;
          padding: 1rem 1.15rem;
          background: var(--bg-surface);
          border: 1px solid var(--border-color);
          border-radius: var(--radius-lg, 12px);
          box-shadow: 0 1px 3px rgba(0,0,0,0.04);
        }
        .act-stat-card p { color: var(--text-secondary); font-size: 0.8rem; margin: 0; }
        .act-stat-card h3 { margin: 0.15rem 0 0; font-size: 1.35rem; }

        /* ── Two-column row ──────────────────────────────────── */
        .act-row {
          display: grid;
          grid-template-columns: 1fr 1fr;
          gap: 1rem;
          margin-bottom: 1rem;
        }

        /* ── Section cards ───────────────────────────────────── */
        .act-section { padding: 1.15rem; }
        .act-section h2 {
          display: flex; align-items: center; gap: 0.5rem;
          font-size: 1rem; font-weight: 700; margin: 0 0 0.85rem;
        }

        /* ── Bar chart ───────────────────────────────────────── */
        .act-bar-chart { display: flex; flex-direction: column; gap: 0.55rem; }
        .act-bar-row  { display: flex; align-items: center; gap: 0.5rem; }
        .act-bar-label { width: 110px; font-size: 0.8rem; font-weight: 600; flex-shrink: 0; }
        .act-bar-track { flex: 1; height: 18px; background: var(--sidebar-hover); border-radius: 6px; overflow: hidden; }
        .act-bar-fill  { height: 100%; background: var(--primary-blue); border-radius: 6px; transition: width 0.45s cubic-bezier(0.4,0,0.2,1); min-width: 2px; }
        .act-bar-count { width: 36px; text-align: right; font-weight: 700; font-size: 0.82rem; color: var(--text-secondary); }

        /* ── Tables ──────────────────────────────────────────── */
        .act-table { width: 100%; border-collapse: collapse; font-size: 0.85rem; }
        .act-table th {
          text-align: left; padding: 0.5rem 0.6rem;
          border-bottom: 2px solid var(--border-color);
          color: var(--text-secondary); font-size: 0.72rem;
          font-weight: 700; text-transform: uppercase; letter-spacing: 0.04em;
        }
        .act-table td { padding: 0.5rem 0.6rem; border-bottom: 1px solid var(--border-color); }

        /* ── Funnel ──────────────────────────────────────────── */
        .act-funnel { display: flex; flex-direction: column; gap: 0.65rem; margin-top: 0.5rem; }
        .act-funnel-stage { position: relative; }
        .act-funnel-bar {
          height: 32px; border-radius: 8px;
          display: flex; align-items: center; padding: 0 12px;
          color: white; font-weight: 700; font-size: 0.85rem;
          transition: width 0.5s cubic-bezier(0.4,0,0.2,1);
        }
        .act-funnel-label {
          display: flex; align-items: center; gap: 0.4rem;
          margin-top: 2px; font-size: 0.8rem; font-weight: 600; color: #334155;
        }
        .act-funnel-pct { color: var(--text-secondary); font-weight: 500; }
        .act-funnel-arrow { display: none; }

        /* ── Activity feed ───────────────────────────────────── */
        .act-feed {
          display: flex; flex-direction: column; gap: 0.35rem;
          max-height: 230px; overflow-y: auto;
          border: 1px solid var(--border-color); border-radius: 8px; padding: 0.25rem 0;
        }
        .act-feed-item {
          display: flex; align-items: center; gap: 0.45rem;
          padding: 0.4rem 0.6rem;
          border-bottom: 1px solid var(--border-color); flex-wrap: wrap;
        }
        .act-event-badge {
          display: inline-block; padding: 0.15rem 0.55rem;
          border-radius: 999px; font-size: 0.72rem; font-weight: 700;
          background: rgba(59, 130, 246, 0.15); color: #60A5FA; white-space: nowrap;
        }
        .act-event-badge.danger  { background: rgba(239, 68, 68, 0.15); color: #FCA5A5; }
        .act-event-badge.success { background: rgba(16, 185, 129, 0.15); color: #34D399; }
        .act-feed-screen { font-size: 0.75rem; color: var(--text-secondary); font-weight: 600; text-transform: capitalize; }
        .act-feed-meta {
          font-size: 0.74rem; color: #94A3B8; font-style: italic;
          max-width: 120px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap;
        }
        .act-feed-time { margin-left: auto; font-size: 0.7rem; color: var(--text-secondary); white-space: nowrap; }

        /* ══════════════════════════════════════════════════════
           MOBILE  (≤ 640px)
           ══════════════════════════════════════════════════════ */
        @media (max-width: 640px) {
          .act-header {
            flex-direction: column;
            align-items: flex-start;
            gap: 0.6rem;
            margin-bottom: 1rem;
          }
          .act-header h1 { font-size: 1.25rem; }
          .act-header p  { font-size: 0.82rem; }

          .act-range-pills { width: 100%; justify-content: space-between; gap: 0.25rem; }
          .act-pill { flex: 1; padding: 0.5rem 0.4rem; font-size: 0.8rem; min-width: 0; }

          .act-cards {
            grid-template-columns: 1fr 1fr;
            gap: 0.6rem;
          }
          .act-stat-card { padding: 0.75rem 0.85rem; gap: 0.55rem; }
          .act-stat-card h3 { font-size: 1.15rem; }
          .act-stat-card p  { font-size: 0.73rem; }

          .act-row { grid-template-columns: 1fr; gap: 0.75rem; }

          .act-section { padding: 0.85rem; }
          .act-section h2 { font-size: 0.92rem; }

          .act-bar-label { width: 85px; font-size: 0.75rem; }
          .act-bar-track { height: 14px; }
          .act-bar-count { font-size: 0.75rem; width: 28px; }

          .act-table { font-size: 0.78rem; }
          .act-table th { font-size: 0.68rem; padding: 0.4rem 0.45rem; }
          .act-table td { padding: 0.4rem 0.45rem; }

          .act-funnel-bar { height: 26px; font-size: 0.78rem; }
          .act-funnel-label { font-size: 0.75rem; }

          .act-feed { max-height: 200px; }
          .act-feed-item { gap: 0.35rem; padding: 0.35rem 0.5rem; }
          .act-event-badge { font-size: 0.68rem; padding: 0.1rem 0.4rem; }
          .act-feed-meta { max-width: 90px; }
          .act-feed-time { font-size: 0.65rem; }
        }

        /* ══════════════════════════════════════════════════════
           TABLET  (641px – 900px)
           ══════════════════════════════════════════════════════ */
        @media (min-width: 641px) and (max-width: 900px) {
          .act-row { grid-template-columns: 1fr; }
          .act-cards { grid-template-columns: repeat(2, 1fr); }
          .act-bar-label { width: 100px; }
        }
      `}</style>
    </Layout>
  );
};

export default Activity;
