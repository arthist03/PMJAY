import { useMemo, useState } from 'react';
import { Download, Crown, Users as UsersIcon, IndianRupee, Clock, Gift, XCircle, CheckCircle } from 'lucide-react';
import { format } from 'date-fns';
import { doc, updateDoc, Timestamp } from 'firebase/firestore';
import toast from 'react-hot-toast';
import Layout from '../components/Layout';
import DataTable from '../components/DataTable';
import Badge from '../components/Badge';
import Modal from '../components/Modal';
import { useCollection } from '../hooks/useFirestore';
import { useExport } from '../hooks/useExport';
import { useAuth } from '../hooks/authContext';
import { db } from '../firebase';

const Subscriptions = () => {
  const { user: currentUser } = useAuth();
  const { data: users, loading } = useCollection('users');
  const { exportToExcel } = useExport();
  const [searchTerm, setSearchTerm] = useState('');
  const [planFilter, setPlanFilter] = useState('');
  const [selectedUserId, setSelectedUserId] = useState(null);

  const isSuperAdmin = currentUser?.role === 'super_admin';

  // ── Process subscription data ──
  const rows = useMemo(() => {
    return users
      .filter(u => u.role !== 'super_admin')
      .map(u => {
        const sub = u.subscription || {};
        const plan = sub.plan || 'free';
        const status = sub.status || 'none';
        const grantedBy = sub.grantedBy || null;
        let endDate = null;
        if (sub.endDate && typeof sub.endDate.toDate === 'function') {
          endDate = sub.endDate.toDate();
        }
        let startDate = null;
        if (sub.startDate && typeof sub.startDate.toDate === 'function') {
          startDate = sub.startDate.toDate();
        }
        let trialEndDate = null;
        if (sub.trialEndDate && typeof sub.trialEndDate.toDate === 'function') {
          trialEndDate = sub.trialEndDate.toDate();
        }

        // Auto-detect expired trials/subscriptions
        const now = new Date();
        let effectivePlan = plan;
        let effectiveStatus = status;
        if (plan === 'trial' && trialEndDate && trialEndDate < now) {
          effectivePlan = 'free';
          effectiveStatus = 'expired';
        } else if (endDate && endDate < now && (status === 'active' || status === 'trialing')) {
          effectivePlan = 'free';
          effectiveStatus = 'expired';
        }

        return {
          ...u,
          subPlan: effectivePlan,
          subStatus: effectiveStatus,
          subGrantedBy: grantedBy,
          subEndDate: endDate,
          subStartDate: startDate,
          subTrialEndDate: trialEndDate,
          subRazorpayId: sub.razorpaySubscriptionId || null,
          // Keep raw values for admin reference
          _rawPlan: plan,
          _rawStatus: status,
        };
      });
  }, [users]);

  // ── Stats ──
  const stats = useMemo(() => {
    const proUsers = rows.filter(r => r.subPlan === 'pro');
    const trialUsers = rows.filter(r => r.subPlan === 'trial');
    const adminGranted = rows.filter(r => r.subGrantedBy === 'admin');
    const monthlyRevenue = proUsers.filter(r => r.subGrantedBy === 'payment').length * 99;
    return {
      total: rows.length,
      pro: proUsers.length,
      trial: trialUsers.length,
      free: rows.length - proUsers.length - trialUsers.length,
      adminGranted: adminGranted.length,
      monthlyRevenue,
    };
  }, [rows]);

  // ── Filter ──
  const filteredRows = useMemo(() => {
    return rows.filter(row => {
      const q = searchTerm.toLowerCase();
      const matchesSearch =
        (row.fullName || '').toLowerCase().includes(q) ||
        (row.email || '').toLowerCase().includes(q);
      const matchesPlan =
        planFilter === '' ? true :
        planFilter === 'pro' ? row.subPlan === 'pro' :
        planFilter === 'trial' ? row.subPlan === 'trial' :
        planFilter === 'free' ? row.subPlan === 'free' :
        planFilter === 'admin' ? row.subGrantedBy === 'admin' :
        planFilter === 'expired' ? row.subStatus === 'expired' : true;
      return matchesSearch && matchesPlan;
    });
  }, [rows, searchTerm, planFilter]);

  const selectedUser = useMemo(() => {
    if (!selectedUserId) return null;
    return rows.find(r => r.id === selectedUserId) || null;
  }, [rows, selectedUserId]);

  // ── Grant / Revoke Pro (admin) ──
  const handleTogglePro = async (user) => {
    if (!isSuperAdmin) return;
    const isPro = user.subPlan === 'pro' || user.subPlan === 'trial';
    const action = isPro ? 'revoke' : 'grant';

    if (!window.confirm(`${isPro ? 'Revoke' : 'Grant'} Pro access for ${user.fullName || user.email}?`)) return;

    try {
      const ref = doc(db, 'users', user.id);
      if (isPro) {
        // Revoke → set to free
        await updateDoc(ref, {
          'subscription.plan': 'free',
          'subscription.status': 'none',
          'subscription.grantedBy': null,
          'subscription.endDate': null,
          'aiLimit': 15000,
        });
        toast.success(`🔒 Pro revoked from ${user.fullName || 'user'}`);
      } else {
        // Grant → 30-day Pro
        const endDate = new Date();
        endDate.setDate(endDate.getDate() + 30);
        await updateDoc(ref, {
          'subscription.plan': 'pro',
          'subscription.status': 'active',
          'subscription.grantedBy': 'admin',
          'subscription.startDate': Timestamp.now(),
          'subscription.endDate': Timestamp.fromDate(endDate),
          'aiLimit': 50000,
          'aiEnabled': true,
        });
        toast.success(`✅ Pro granted to ${user.fullName || 'user'} (30 days)`);
      }
    } catch (e) {
      console.error(e);
      toast.error(`Failed to ${action} Pro access.`);
    }
  };

  // ── Extend Pro ──
  const handleExtendPro = async () => {
    if (!selectedUser || !isSuperAdmin) return;
    const days = window.prompt('Extend Pro by how many days?', '30');
    if (!days) return;
    const num = parseInt(days, 10);
    if (isNaN(num) || num <= 0) { toast.error('Invalid days'); return; }

    try {
      const currentEnd = selectedUser.subEndDate || new Date();
      const baseDate = currentEnd > new Date() ? currentEnd : new Date();
      const newEnd = new Date(baseDate);
      newEnd.setDate(newEnd.getDate() + num);

      await updateDoc(doc(db, 'users', selectedUser.id), {
        'subscription.plan': 'pro',
        'subscription.status': 'active',
        'subscription.endDate': Timestamp.fromDate(newEnd),
        'subscription.grantedBy': selectedUser.subGrantedBy || 'admin',
        'aiLimit': 50000,
        'aiEnabled': true,
      });
      toast.success(`Extended by ${num} days → expires ${format(newEnd, 'dd MMM yyyy')}`);
    } catch (e) {
      toast.error('Failed to extend');
    }
  };

  // ── Export ──
  const handleExport = async () => {
    const data = filteredRows.map(u => ({
      Name: u.fullName || '-',
      Email: u.email || '-',
      Plan: u.subPlan,
      Status: u.subStatus,
      'Granted By': u.subGrantedBy || '-',
      'Start Date': u.subStartDate ? format(u.subStartDate, 'dd MMM yyyy') : '-',
      'End Date': u.subEndDate ? format(u.subEndDate, 'dd MMM yyyy') : '-',
      'Razorpay ID': u.subRazorpayId || '-',
    }));
    await exportToExcel(data, `Subscriptions_${format(new Date(), 'yyyy-MM-dd')}`);
  };

  // ── Plan badge ──
  const PlanBadge = ({ plan, grantedBy }) => {
    if (plan === 'pro') {
      return (
        <div style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
          <Badge type="info" text="Pro" />
          {grantedBy === 'admin' && (
            <span style={{ fontSize: '0.65rem', color: '#f59e0b', fontWeight: 700, textTransform: 'uppercase' }}>Admin</span>
          )}
        </div>
      );
    }
    if (plan === 'trial') return <Badge type="warning" text="Trial" />;
    return <Badge type="default" text="Free" />;
  };

  const columns = [
    { header: '#', width: '40px', render: (_, i) => <span style={{ color: '#64748b', fontSize: '0.85rem' }}>{i + 1}</span> },
    {
      header: 'User',
      accessor: 'fullName',
      render: (row) => (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '2px' }}>
          <strong style={{ fontSize: '0.92rem' }}>{row.fullName || '-'}</strong>
          <span style={{ fontSize: '0.78rem', color: '#64748b' }}>{row.email || '-'}</span>
        </div>
      ),
    },
    {
      header: 'Plan',
      width: '130px',
      render: (row) => <PlanBadge plan={row.subPlan} grantedBy={row.subGrantedBy} />,
    },
    {
      header: 'Status',
      width: '100px',
      render: (row) => {
        const s = row.subStatus;
        const type = s === 'active' ? 'success' : s === 'trialing' ? 'warning' : s === 'cancelled' ? 'error' : 'default';
        return <Badge type={type} text={s === 'none' ? '—' : s} />;
      },
    },
    {
      header: 'Expires',
      width: '130px',
      render: (row) => {
        if (!row.subEndDate) return <span style={{ color: '#94a3b8' }}>—</span>;
        const isExpired = row.subEndDate < new Date();
        return (
          <span style={{ fontSize: '0.85rem', color: isExpired ? '#ef4444' : '#64748b', fontWeight: isExpired ? 600 : 400 }}>
            {format(row.subEndDate, 'dd MMM yyyy')}
          </span>
        );
      },
    },
    {
      header: 'Source',
      width: '100px',
      render: (row) => {
        if (!row.subGrantedBy) return <span style={{ color: '#94a3b8' }}>—</span>;
        const icon = row.subGrantedBy === 'admin' ? '🛡️' : row.subGrantedBy === 'payment' ? '💳' : '🎁';
        return <span style={{ fontSize: '0.85rem' }}>{icon} {row.subGrantedBy}</span>;
      },
    },
    ...(isSuperAdmin ? [{
      header: 'Pro',
      width: '80px',
      render: (row) => {
        const isPro = row.subPlan === 'pro' || row.subPlan === 'trial';
        return (
          <div className="ai-toggle-wrapper" onClick={() => handleTogglePro(row)} title={isPro ? 'Revoke Pro' : 'Grant Pro'}>
            <button className={`modern-toggle ${isPro ? 'on' : 'off'}`}>
              <span className="modern-toggle-thumb"></span>
            </button>
          </div>
        );
      },
    }] : []),
    {
      header: '',
      width: '80px',
      render: (row) => (
        <button className="btn btn-secondary btn-sm" onClick={() => setSelectedUserId(row.id)}>Details</button>
      ),
    },
  ];

  return (
    <Layout>
      <div className="page-header">
        <div>
          <h1 style={{ fontSize: 'clamp(1.1rem, 4vw, 1.75rem)' }}>Subscriptions</h1>
        </div>
        <div style={{ display: 'flex', gap: '10px' }}>
          <button className="btn btn-success" onClick={handleExport}>
            <Download size={15} /> <span>Export</span>
          </button>
        </div>
      </div>

      {/* ── Stats Grid ── */}
      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(160px, 1fr))', gap: '1rem', marginBottom: '1.25rem' }}>
        <div className="card mini-stat">
          <UsersIcon size={20} color="#6366f1" />
          <div>
            <p style={{ color: '#64748b', fontSize: '0.82rem', margin: 0 }}>Total Users</p>
            <h3 style={{ margin: '0.1rem 0 0', fontSize: '1.3rem' }}>{stats.total}</h3>
          </div>
        </div>
        <div className="card mini-stat">
          <Crown size={20} color="#f59e0b" />
          <div>
            <p style={{ color: '#64748b', fontSize: '0.82rem', margin: 0 }}>Pro Users</p>
            <h3 style={{ margin: '0.1rem 0 0', fontSize: '1.3rem', color: '#f59e0b' }}>{stats.pro}</h3>
          </div>
        </div>
        <div className="card mini-stat">
          <Gift size={20} color="#8b5cf6" />
          <div>
            <p style={{ color: '#64748b', fontSize: '0.82rem', margin: 0 }}>Trial</p>
            <h3 style={{ margin: '0.1rem 0 0', fontSize: '1.3rem' }}>{stats.trial}</h3>
          </div>
        </div>
        <div className="card mini-stat">
          <IndianRupee size={20} color="#10b981" />
          <div>
            <p style={{ color: '#64748b', fontSize: '0.82rem', margin: 0 }}>Est. Monthly</p>
            <h3 style={{ margin: '0.1rem 0 0', fontSize: '1.3rem', color: '#10b981' }}>₹{stats.monthlyRevenue}</h3>
          </div>
        </div>
      </div>

      {/* ── Filters ── */}
      <div className="toolbar card" style={{ marginBottom: '1rem' }}>
        <div className="search-box">
          <input type="text" placeholder="Search by name or email..." value={searchTerm} onChange={e => setSearchTerm(e.target.value)} />
        </div>
        <select value={planFilter} onChange={e => setPlanFilter(e.target.value)}>
          <option value="">All Plans</option>
          <option value="pro">Pro</option>
          <option value="trial">Trial</option>
          <option value="free">Free</option>
          <option value="admin">Admin Granted</option>
          <option value="expired">Expired</option>
        </select>
      </div>

      {/* ── Table ── */}
      <div className="card">
        <DataTable columns={columns} data={filteredRows} />
        {loading && <div style={{ padding: '1rem' }}>Loading subscriptions...</div>}
      </div>

      {/* ── Detail Modal ── */}
      <Modal isOpen={Boolean(selectedUserId)} onClose={() => setSelectedUserId(null)} title="Subscription Details">
        {selectedUser && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
            <div style={{ background: 'var(--bg-surface-hover)', border: '1px solid var(--border-color)', borderRadius: '12px', padding: '1rem' }}>
              <h3 style={{ margin: 0, fontSize: '1.1rem' }}>{selectedUser.fullName || 'Unknown'}</h3>
              <p style={{ margin: '0.25rem 0 0.5rem', color: '#64748b', fontSize: '0.9rem' }}>{selectedUser.email}</p>
              <div style={{ display: 'flex', gap: '0.5rem', flexWrap: 'wrap' }}>
                <PlanBadge plan={selectedUser.subPlan} grantedBy={selectedUser.subGrantedBy} />
                <Badge type={selectedUser.subStatus === 'active' ? 'success' : 'default'} text={selectedUser.subStatus || 'none'} />
              </div>
            </div>

            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '0.75rem' }}>
              <div style={{ border: '1px solid var(--border-color)', borderRadius: '10px', padding: '0.65rem 0.75rem' }}>
                <label style={{ fontSize: '0.75rem', fontWeight: 700, color: '#64748b', textTransform: 'uppercase' }}>Plan</label>
                <strong style={{ display: 'block', fontSize: '1rem', marginTop: '0.2rem' }}>{selectedUser.subPlan}</strong>
              </div>
              <div style={{ border: '1px solid var(--border-color)', borderRadius: '10px', padding: '0.65rem 0.75rem' }}>
                <label style={{ fontSize: '0.75rem', fontWeight: 700, color: '#64748b', textTransform: 'uppercase' }}>Source</label>
                <strong style={{ display: 'block', fontSize: '1rem', marginTop: '0.2rem' }}>{selectedUser.subGrantedBy || '—'}</strong>
              </div>
              <div style={{ border: '1px solid var(--border-color)', borderRadius: '10px', padding: '0.65rem 0.75rem' }}>
                <label style={{ fontSize: '0.75rem', fontWeight: 700, color: '#64748b', textTransform: 'uppercase' }}>Start Date</label>
                <strong style={{ display: 'block', fontSize: '1rem', marginTop: '0.2rem' }}>
                  {selectedUser.subStartDate ? format(selectedUser.subStartDate, 'dd MMM yyyy') : '—'}
                </strong>
              </div>
              <div style={{ border: '1px solid var(--border-color)', borderRadius: '10px', padding: '0.65rem 0.75rem' }}>
                <label style={{ fontSize: '0.75rem', fontWeight: 700, color: '#64748b', textTransform: 'uppercase' }}>End Date</label>
                <strong style={{ display: 'block', fontSize: '1rem', marginTop: '0.2rem', color: selectedUser.subEndDate && selectedUser.subEndDate < new Date() ? '#ef4444' : 'inherit' }}>
                  {selectedUser.subEndDate ? format(selectedUser.subEndDate, 'dd MMM yyyy') : '—'}
                </strong>
              </div>
              <div style={{ border: '1px solid var(--border-color)', borderRadius: '10px', padding: '0.65rem 0.75rem' }}>
                <label style={{ fontSize: '0.75rem', fontWeight: 700, color: '#64748b', textTransform: 'uppercase' }}>Token Limit</label>
                <strong style={{ display: 'block', fontSize: '1rem', marginTop: '0.2rem' }}>
                  {selectedUser.subPlan === 'pro' ? '50,000' : '15,000'} /day
                </strong>
              </div>
              <div style={{ border: '1px solid var(--border-color)', borderRadius: '10px', padding: '0.65rem 0.75rem' }}>
                <label style={{ fontSize: '0.75rem', fontWeight: 700, color: '#64748b', textTransform: 'uppercase' }}>Razorpay ID</label>
                <strong style={{ display: 'block', fontSize: '0.82rem', marginTop: '0.2rem', wordBreak: 'break-all' }}>
                  {selectedUser.subRazorpayId || '—'}
                </strong>
              </div>
            </div>

            {isSuperAdmin && (
              <div style={{ display: 'flex', gap: '0.5rem', flexWrap: 'wrap', marginTop: '0.5rem' }}>
                <button className="btn btn-primary btn-sm" onClick={() => handleTogglePro(selectedUser)}>
                  {selectedUser.subPlan === 'pro' ? '🔒 Revoke Pro' : '✅ Grant Pro (30 days)'}
                </button>
                {(selectedUser.subPlan === 'pro' || selectedUser.subPlan === 'trial') && (
                  <button className="btn btn-secondary btn-sm" onClick={handleExtendPro}>
                    <Clock size={14} style={{ marginRight: '4px' }} /> Extend
                  </button>
                )}
              </div>
            )}
          </div>
        )}
      </Modal>

      <style>{`
        .mini-stat {
          display: flex;
          align-items: center;
          gap: 0.75rem;
        }
        .toolbar {
          display: flex;
          gap: 0.75rem;
          align-items: center;
          flex-wrap: wrap;
        }
        .search-box {
          flex: 1;
          min-width: 200px;
        }
        .search-box input {
          width: 100%;
          padding: 0.5rem;
          border: 1px solid var(--border-color);
          border-radius: var(--radius-md);
          background: var(--bg-surface-hover);
          color: var(--text-main);
        }
        select {
          padding: 0.5rem;
          border: 1px solid var(--border-color);
          border-radius: var(--radius-md);
          background: var(--bg-surface-hover);
          color: var(--text-main);
        }
      `}</style>
    </Layout>
  );
};

export default Subscriptions;
