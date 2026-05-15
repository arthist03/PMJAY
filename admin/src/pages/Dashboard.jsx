import { useMemo } from 'react';
import { Users, UserCheck, UserX, Star, MessageSquare, Bot, Gauge, Smartphone, Monitor } from 'lucide-react';
import { BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, PieChart, Pie, Cell, Legend } from 'recharts';
import Layout from '../components/Layout';
import StatCard from '../components/StatCard';
import SkeletonLoader from '../components/SkeletonLoader';
import { useCollection } from '../hooks/useFirestore';
import { getAiUsageSummary } from '../utils/aiUsage';
import { format } from 'date-fns';
import '../styles/global.css';

const Dashboard = () => {
    // Fetch collections
    const { data: users, loading: usersLoading } = useCollection('users');
    const { data: feedback, loading: feedbackLoading } = useCollection('feedback');

    // Calculate Stats
    const stats = useMemo(() => {
        if (usersLoading || feedbackLoading) return null;

        const totalUsers = users.length;
        
        const startOfToday = new Date();
        startOfToday.setHours(0, 0, 0, 0);
        const startOfTodayTs = startOfToday.getTime();

        const activeUsers = users.filter(u => {
            const ts = u.lastActiveAt || u.lastLogin;
            if (!ts) return false;
            const ms = typeof ts.toDate === 'function' ? ts.toDate().getTime() : new Date(ts).getTime();
            return ms >= startOfTodayTs;
        }).length;

        const deactivatedUsers = users.filter(u => u.isActive === false).length;
        const proUsers = users.filter(u => u.subscription?.plan === 'pro' || u.subscription?.plan === 'trial').length;
        const conversionRate = totalUsers > 0 ? Math.round((proUsers / totalUsers) * 100) : 0;
        const totalFeedback = feedback.length;
        const aiSummaries = users.map(getAiUsageSummary);
        const totalAiRequestsToday = aiSummaries.reduce((acc, item) => acc + item.todayUsed, 0);

        const androidUsers = users.filter(u => (u.platform || u.activeSession?.platform) === 'android').length;
        const iosUsers = users.filter(u => (u.platform || u.activeSession?.platform) === 'ios').length;
        const webUsers = users.filter(u => (u.platform || u.activeSession?.platform) === 'web').length;

        const avgRating = totalFeedback > 0
            ? (feedback.reduce((acc, curr) => acc + (Number(curr.rating) || 0), 0) / totalFeedback).toFixed(1)
            : 0;

        return { totalUsers, activeUsers, proUsers, deactivatedUsers, conversionRate, totalFeedback, avgRating, totalAiRequestsToday, androidUsers, iosUsers, webUsers };
    }, [users, feedback, usersLoading, feedbackLoading]);

    // Prepare Chart Data
    const departmentData = useMemo(() => {
        if (usersLoading) return [];
        const deptCounts = {};
        users.forEach(user => {
            let dept = user.department || 'Unknown';
            if (dept.length > 18) dept = dept.substring(0, 16) + '..'; // Shorten extremely long names
            deptCounts[dept] = (deptCounts[dept] || 0) + 1;
        });

        const sorted = Object.entries(deptCounts)
            .map(([name, count]) => ({ name, count }))
            .sort((a, b) => b.count - a.count);

        if (sorted.length > 6) {
            const top5 = sorted.slice(0, 5);
            const othersCount = sorted.slice(5).reduce((acc, curr) => acc + curr.count, 0);
            return [...top5, { name: 'Others', count: othersCount }];
        }
        return sorted;
    }, [users, usersLoading]);

    const ratingData = useMemo(() => {
        if (feedbackLoading) return [];
        const counts = { 1: 0, 2: 0, 3: 0, 4: 0, 5: 0 };
        feedback.forEach(item => {
            const r = Math.round(Number(item.rating) || 0);
            if (counts[r] !== undefined) counts[r]++;
        });
        return [
            { name: '1 Star', value: counts[1], color: '#D90000' },
            { name: '2 Stars', value: counts[2], color: '#FFA600' },
            { name: '3 Stars', value: counts[3], color: '#FACC15' },
            { name: '4 Stars', value: counts[4], color: '#A3E635' },
            { name: '5 Stars', value: counts[5], color: '#009C46' },
        ].filter(item => item.value > 0);
    }, [feedback, feedbackLoading]);

    // Recent Activity
    const recentUsers = useMemo(() => {
        // Sort by joinedAt or similar if available, otherwise just take last 10
        // Assuming 'createdAt' or just order in array (which is random in Firestore without sort)
        // Sort by timestamp or createdAt
        return [...users].sort((a, b) => {
            const timeA = a.timestamp?.seconds || a.createdAt?.seconds || 0;
            const timeB = b.timestamp?.seconds || b.createdAt?.seconds || 0;
            return timeB - timeA;
        }).slice(0, 10);
    }, [users]);

    const recentFeedback = useMemo(() => {
        return [...feedback].sort((a, b) => {
            const timeA = a.timestamp?.seconds || a.createdAt?.seconds || 0;
            const timeB = b.timestamp?.seconds || b.createdAt?.seconds || 0;
            return timeB - timeA;
        }).slice(0, 5);
    }, [feedback]);


    const isLoading = usersLoading || feedbackLoading;

    return (
        <>
            <Layout>
                <div className="dashboard-header">
                    <h1>Dashboard</h1>
                    <p className="subtitle">Welcome back, Admin</p>
                </div>

                {isLoading ? (
                    <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(200px, 1fr))', gap: '1.5rem', marginBottom: '2rem' }}>
                        <SkeletonLoader height="120px" count={7} />
                    </div>
                ) : (
                    <div className="stats-grid">
                        <StatCard index={0} icon={Users} title="Total Users" value={stats.totalUsers} color="#0080FF" delay={0} />
                        <StatCard index={1} icon={UserCheck} title="Active Today" value={stats.activeUsers} color="#009C46" delay={100} />
                        <StatCard index={2} icon={Star} title="Pro Users" value={stats.proUsers} color="#f59e0b" delay={200} />
                        <StatCard index={3} icon={Smartphone} title="Android" value={stats.androidUsers} color="#10B981" delay={300} />
                        <StatCard index={4} icon={Smartphone} title="iOS" value={stats.iosUsers} color="#94A3B8" delay={400} />
                        <StatCard index={5} icon={Monitor} title="Web App" value={stats.webUsers} color="#3B82F6" delay={500} />
                        <StatCard index={6} icon={Gauge} title="Pro Conversion" value={stats.conversionRate + '%'} color="#A3E635" delay={600} />
                        <StatCard index={7} icon={Star} title="Avg Rating" value={stats.avgRating} color="#FFA600" delay={700} />
                    </div>
                )}

                <div className="charts-grid">
                    <div className="card chart-card">
                        <h3>Users by Department</h3>
                        <div style={{ height: '300px', marginTop: '1rem' }}>
                            {isLoading ? <SkeletonLoader height="300px" /> : (
                                <ResponsiveContainer width="100%" height="100%">
                                    <BarChart data={departmentData} layout="vertical" margin={{ top: 10, right: 30, left: 20, bottom: 0 }}>
                                        <CartesianGrid strokeDasharray="3 3" horizontal={true} vertical={false} stroke="var(--border-color)" />
                                        <XAxis type="number" axisLine={false} tickLine={false} tick={{ fontSize: 12, fill: 'var(--text-secondary)' }} allowDecimals={false} />
                                        <YAxis type="category" dataKey="name" axisLine={false} tickLine={false} width={110} tick={{ fontSize: 12, fill: 'var(--text-main)', fontWeight: 500 }} />
                                        <Tooltip cursor={{ fill: 'var(--bg-surface-hover)' }} contentStyle={{ backgroundColor: 'var(--bg-surface)', borderRadius: '8px', border: '1px solid var(--border-color)', color: 'var(--text-main)' }} itemStyle={{ color: 'var(--text-main)' }} />
                                        <Bar dataKey="count" fill="var(--primary-blue)" radius={[0, 6, 6, 0]} barSize={28} />
                                    </BarChart>
                                </ResponsiveContainer>
                            )}
                        </div>
                    </div>

                    <div className="card chart-card">
                        <h3>Feedback Ratings</h3>
                        <div style={{ height: '300px', marginTop: '1rem' }}>
                            {isLoading ? <SkeletonLoader height="300px" /> : (
                                <ResponsiveContainer width="100%" height="100%">
                                    <PieChart>
                                        <Pie
                                            data={ratingData}
                                            cx="50%"
                                            cy="50%"
                                            innerRadius={60}
                                            outerRadius={100}
                                            paddingAngle={5}
                                            dataKey="value"
                                        >
                                            {ratingData.map((entry, index) => (
                                                <Cell key={`cell-\${index}`} fill={entry.color} />
                                            ))}
                                        </Pie>
                                        <Tooltip contentStyle={{ backgroundColor: 'var(--bg-surface)', borderRadius: '8px', border: '1px solid var(--border-color)', color: 'var(--text-main)' }} itemStyle={{ color: 'var(--text-main)' }} />
                                        <Legend verticalAlign="bottom" height={36} wrapperStyle={{ color: 'var(--text-secondary)' }} />
                                    </PieChart>
                                </ResponsiveContainer>
                            )}
                        </div>
                    </div>
                </div>

                <div className="tables-grid">
                    <div className="card">
                        <h3>Recent Users</h3>
                        <div className="table-responsive">
                            <table className="simple-table">
                                <thead>
                                    <tr>
                                        <th>Name</th>
                                        <th>Dept</th>
                                        <th>Joined</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    {isLoading ? Array(5).fill(0).map((_, i) => <tr key={i}><td><SkeletonLoader height="20px" /></td><td><SkeletonLoader height="20px" /></td><td><SkeletonLoader height="20px" /></td></tr>) :
                                        recentUsers.length === 0 ? <tr><td colSpan="3">No users yet</td></tr> :
                                            recentUsers.map(user => (
                                                <tr key={user.id}>
                                                    <td style={{ fontWeight: 500 }}>{user.fullName || user.email || 'N/A'}</td>
                                                    <td style={{ color: 'var(--text-secondary)' }}>{user.department || '-'}</td>
                                                    <td style={{ fontSize: '0.85rem' }}>
                                                        {(() => {
                                                            const ts = user.timestamp || user.createdAt;
                                                            if (ts && typeof ts.toDate === 'function') return format(ts.toDate(), 'dd MMM yyyy');
                                                            if (ts) {
                                                                try { return format(new Date(ts), 'dd MMM yyyy'); } catch (e) { return '-'; }
                                                            }
                                                            return '-';
                                                        })()}
                                                    </td>
                                                </tr>
                                            ))}
                                </tbody>
                            </table>
                        </div>
                    </div>

                    <div className="card">
                        <h3>Recent Feedback</h3>
                        <div className="table-responsive">
                            <table className="simple-table">
                                <thead>
                                    <tr>
                                        <th>Dept</th>
                                        <th>Rating</th>
                                        <th>Date</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    {isLoading ? Array(5).fill(0).map((_, i) => <tr key={i}><td><SkeletonLoader height="20px" /></td><td><SkeletonLoader height="20px" /></td><td><SkeletonLoader height="20px" /></td></tr>) :
                                        recentFeedback.length === 0 ? <tr><td colSpan="3">No feedback yet</td></tr> :
                                            recentFeedback.map(item => (
                                                <tr key={item.id}>
                                                    <td style={{ fontWeight: 500 }}>{item.department || '-'}</td>
                                                    <td>
                                                        <div style={{ display: 'flex', gap: '2px' }}>
                                                            {[...Array(5)].map((_, i) => (
                                                                <Star key={i} size={12} fill={i < item.rating ? "#FFA600" : "none"} color={i < item.rating ? "#FFA600" : "#CBD5E1"} />
                                                            ))}
                                                        </div>
                                                    </td>
                                                    <td style={{ fontSize: '0.85rem' }}>
                                                        {(() => {
                                                            const ts = item.timestamp || item.createdAt;
                                                            if (ts && typeof ts.toDate === 'function') return format(ts.toDate(), 'dd MMM');
                                                            if (ts) {
                                                                try { return format(new Date(ts), 'dd MMM'); } catch (e) { return '-'; }
                                                            }
                                                            return '-';
                                                        })()}
                                                    </td>
                                                </tr>
                                            ))}
                                </tbody>
                            </table>
                        </div>
                    </div>
                </div>
            </Layout>

            <style>{`
                .stats-grid {
                    display: flex;
                    flex-direction: row;
                    flex-wrap: nowrap;
                    justify-content: center;
                    align-items: center;
                    margin-bottom: var(--spacing-xl);
                    padding: 1rem 0 2rem;
                    overflow-x: auto;
                    overflow-y: visible;
                }

                /* Mobile padding for horizontal scrolling */
                @media (max-width: 768px) {
                    .stats-grid {
                        justify-content: flex-start;
                        padding-left: 1rem;
                        padding-right: 1rem;
                    }
                }

                .charts-grid {
                    display: grid;
                    grid-template-columns: repeat(auto-fit, minmax(400px, 1fr));
                    gap: var(--spacing-lg);
                    margin-bottom: var(--spacing-xl);
                }

                .tables-grid {
                    display: grid;
                    grid-template-columns: repeat(auto-fit, minmax(400px, 1fr));
                    gap: var(--spacing-lg);
                }

                .dashboard-header {
                    margin-bottom: var(--spacing-xl);
                }

                .subtitle {
                    color: var(--text-secondary);
                    margin-top: var(--spacing-xs);
                }

                .simple-table {
                    width: 100%;
                    border-collapse: collapse;
                    margin-top: var(--spacing-md);
                }

                .simple-table th {
                    text-align: left;
                    font-size: 0.75rem;
                    color: var(--text-secondary);
                    text-transform: uppercase;
                    padding-bottom: var(--spacing-sm);
                    border-bottom: 1px solid var(--border-color);
                }

                .simple-table td {
                    padding: var(--spacing-md) 0;
                    border-bottom: 1px solid var(--border-color);
                    font-size: 0.9rem;
                }
                
                .simple-table tr:last-child td {
                    border-bottom: none;
                }

                @media (max-width: 768px) {
                    .charts-grid, .tables-grid {
                        grid-template-columns: 1fr;
                    }
                }
            `}</style>
        </>
    );
};

export default Dashboard;
