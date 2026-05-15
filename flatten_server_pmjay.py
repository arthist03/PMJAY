import json, math

with open('server/assets/PMJAY_packages.json', 'r', encoding='utf-8') as f:
    data = json.load(f)


def safe_str(val, default=''):
    """Return a string, replacing NaN/None with the default."""
    if val is None:
        return default
    if isinstance(val, float) and math.isnan(val):
        return default
    return str(val)


def safe_num(val, default=0):
    """Return a number, replacing NaN/None with the default."""
    if val is None:
        return default
    if isinstance(val, float) and math.isnan(val):
        return default
    return val


flat = []
sr = 1
for s in data.get('specialities', []):
    for p in s.get('procedures', []):
        for v in p.get('variants', []):
            rate = safe_num(v.get('package_amount', 0), 0)
            
            pre_inv = safe_str(v.get('pre_investigations', ''))
            special = safe_str(p.get('special_conditions', ''))
            pre_auth = (special + '\n' + pre_inv).strip() if special else pre_inv

            flat.append({
                "sr_no": sr,
                "procedure_type": safe_str(v.get('procedure_type'), 'Regular'),
                "speciality": safe_str(s.get('name')),
                "package_code": safe_str(p.get('id')),
                "package_name": safe_str(p.get('name')),
                "package_amount": rate,
                "reservance": safe_str(v.get('reservance')),
                "implants": safe_str(v.get('implants')),
                "stratification": safe_str(v.get('stratification')),
                "pre_investigations": pre_auth,
                "post_investigations": safe_str(v.get('post_investigations')),
                "preauth_required": safe_str(v.get('preauth_required')),
                "is_applicable_in_state": safe_str(v.get('is_applicable_in_state')),
                "rf_percentage": safe_num(v.get('rf_percentage', 0.0), 0.0)
            })
            sr += 1

with open('server/assets/PMJAY_flattened.json', 'w', encoding='utf-8') as f:
    json.dump(flat, f, indent=2, allow_nan=False)

print(f"Done: {len(flat)} packages")
