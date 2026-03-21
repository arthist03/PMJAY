import { Navigate } from 'react-router-dom';
import { useAuth } from '../hooks/authContext';

const ProtectedRoute = ({ children }) => {
    const { user, isAdmin, loading } = useAuth();

    if (loading) {
        return (
            <div style={{ display: 'flex', justifyContent: 'center', alignItems: 'center', height: '100vh', backgroundColor: '#F0F4F8' }}>
                <div className="spinner" style={{ borderTopColor: '#0080FF', width: '3rem', height: '3rem', borderWidth: '4px' }}></div>
            </div>
        );
    }

    if (!user || !isAdmin) {
        return <Navigate to="/login" replace />;
    }

    return children;
};

export default ProtectedRoute;
