import '../styles/global.css';

const Badge = ({ type, text }) => {
    const getStyle = () => {
        switch (type) {
            case 'active':
            case 'success':
                return { bg: '#E6F6ED', color: '#009C46' };
            case 'inactive':
            case 'error':
            case 'danger':
                return { bg: '#FEF2F2', color: '#D90000' };
            case 'warning':
                return { bg: '#FFFBE6', color: '#FFA600' };
            case 'info':
            default:
                return { bg: '#E0F2FE', color: '#0080FF' };
        }
    };

    const style = getStyle();

    return (
        <span className="badge" style={{ backgroundColor: style.bg, color: style.color }}>
            {text}
            <style>{`
        .badge {
          display: inline-flex;
          align-items: center;
          padding: 0.25rem 0.75rem;
          border-radius: 100px;
          font-size: 0.75rem;
          font-weight: 600;
          text-transform: uppercase;
          letter-spacing: 0.05em;
        }
      `}</style>
        </span>
    );
};

export default Badge;
